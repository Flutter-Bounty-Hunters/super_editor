import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_seed_data.dart";
import "package:flutter/foundation.dart";

/// Central state controller for the Google Antigravity App clone.
///
/// Manages projects, conversations, navigation history, split view, sidebar/overview/side-panel
/// layout state, tabs + reopen stack, inline artifact & diff comments, composer quotes/attachments,
/// Proceed & Fork workflows, Command Palette, and Find bar state.
class AntigravityWorkspaceController extends ChangeNotifier {
  static bool _fuzzyMatches(String text, String query) {
    final lower = text.toLowerCase();
    if (lower.contains(query)) {
      return true;
    }
    var qi = 0;
    for (var i = 0; i < lower.length && qi < query.length; i++) {
      if (lower[i] == query[qi]) {
        qi++;
      }
    }
    return qi == query.length;
  }

  AntigravityWorkspaceController({
    List<AntigravityProject>? initialProjects,
    List<AntigravityConversation>? initialConversations,
    bool openDefaultSidePanel = true,
    this.customModelLabel,
  })  : _projects = initialProjects ?? AntigravitySeedData.createInitialProjects(),
        _conversations = initialConversations ?? AntigravitySeedData.createInitialConversations() {
    _activeConversationId = _conversations.first.id;
    _history.add(_activeConversationId);
    _historyIndex = 0;

    if (openDefaultSidePanel && activeConversation.artifacts.isNotEmpty) {
      final firstArtifact = activeConversation.artifacts.first;
      _sidePanelTabs.add(
        SidePanelTab(
          id: "tab_${firstArtifact.id}",
          kind: SidePanelTabKind.artifact,
          title: firstArtifact.title,
          artifactId: firstArtifact.id,
        ),
      );
      _activeSidePanelTabId = _sidePanelTabs.first.id;
      _isSidePanelOpen = true;
    } else {
      _isSidePanelOpen = false;
    }
  }

  /// Creates a controller pre-seeded with the Screen 1 (`01_main_window_dark_browser`)
  /// projects, conversations, and built-in Browser side panel.
  factory AntigravityWorkspaceController.screen1BrowserShowcase() {
    return AntigravityWorkspaceController(
      initialProjects: AntigravitySeedData.createScreen1Projects(),
      initialConversations: AntigravitySeedData.createScreen1Conversations(),
      openDefaultSidePanel: false,
    )..openBrowserTab(url: "https://antigravity.google");
  }

  final List<AntigravityProject> _projects;
  final List<AntigravityConversation> _conversations;
  final List<String> _history = [];
  var _historyIndex = 0;

  late String _activeConversationId;
  String? _splitConversationId;
  var _isSplitHorizontal = true; // true = Split Right, false = Split Down

  // Layout visibility
  var _isSidebarOpen = true;
  var _isOverviewPanelOpen = false;
  var _isSidePanelOpen = true;
  var _isSidePanelMaximized = false;
  var _showArtifactOutlineRail = false;
  var _showReviewFileSidebar = true;

  // Overview visible sections (matches S02 default; additional sections toggleable via `⋮`)
  final _visibleOverviewSections = {
    "Artifacts",
  };

  // Side panel tabs & undo close stack
  final List<SidePanelTab> _sidePanelTabs = [];
  final List<SidePanelTab> _closedTabsStack = [];
  String? _activeSidePanelTabId;

  // Composer configuration
  final String? customModelLabel;
  AntigravityModel _selectedModel = AntigravityModel.gemini4Neon;
  ReasoningEffort _reasoningEffort = ReasoningEffort.medium;
  PermissionPreset _permissionPreset = PermissionPreset.defaultMode;
  var _isVoiceModeActive = false;
  var _isDictating = false;

  // Review pane state
  DiffCompareScope _diffScope = DiffCompareScope.uncommitted;
  var _isSplitDiffMode = false;

  // Inline comments (both pending & submitted, keyed by id)
  final List<InlineReviewComment> _inlineComments = [];

  // Pending quoted selections & attachments docked on the composer
  final List<QuotedContextChip> _pendingQuotes = [];
  final List<String> _pendingAttachments = [];

  // Overlays
  CommandPaletteCategory? _commandPaletteCategory;
  var _isFindBarOpen = false;
  var _findQuery = "";
  var _findMatchCase = false;
  var _findWholeWord = false;
  var _findUseRegex = false;
  var _activeFindMatchIndex = 0;

  // Toast / ephemeral status banner (e.g., "Copied to clipboard", "Committed 1 file")
  String? _statusMessage;

  // Counter for deterministic IDs
  var _idCounter = 100;
  var _composerFocusRequestCount = 0;

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  List<AntigravityProject> get projects => List.unmodifiable(_projects);
  List<AntigravityConversation> get conversations => List.unmodifiable(_conversations);

  String get activeConversationId => _activeConversationId;
  AntigravityConversation get activeConversation =>
      _conversations.firstWhere((c) => c.id == _activeConversationId, orElse: () => _conversations.first);

  AntigravityProject get activeProject =>
      projectById(activeConversation.projectId) ?? _projects.first;

  String? get splitConversationId => _splitConversationId;
  bool get isSplitViewOpen => _splitConversationId != null;
  bool get isSplitHorizontal => _isSplitHorizontal;
  AntigravityConversation? get splitConversation =>
      _splitConversationId == null ? null : conversationById(_splitConversationId!);

  bool get canGoBack => _historyIndex > 0;
  bool get canGoForward => _historyIndex < _history.length - 1;

  bool get isSidebarOpen => _isSidebarOpen;
  bool get isOverviewPanelOpen => _isOverviewPanelOpen;
  bool get isSidePanelOpen => _isSidePanelOpen;
  bool get isSidePanelMaximized => _isSidePanelMaximized;
  bool get showArtifactOutlineRail => _showArtifactOutlineRail;
  bool get showReviewFileSidebar => _showReviewFileSidebar;
  Set<String> get visibleOverviewSections => Set.unmodifiable(_visibleOverviewSections);

  List<SidePanelTab> get sidePanelTabs => List.unmodifiable(_sidePanelTabs);
  String? get activeSidePanelTabId => _activeSidePanelTabId;
  SidePanelTab? get activeSidePanelTab {
    if (_activeSidePanelTabId == null) {
      return null;
    }
    for (final tab in _sidePanelTabs) {
      if (tab.id == _activeSidePanelTabId) {
        return tab;
      }
    }
    return _sidePanelTabs.isEmpty ? null : _sidePanelTabs.first;
  }

  AntigravityModel get selectedModel => _selectedModel;
  String get selectedModelDisplayName => customModelLabel ?? _selectedModel.displayName;
  ReasoningEffort get reasoningEffort => _reasoningEffort;
  PermissionPreset get permissionPreset => _permissionPreset;
  bool get isVoiceModeActive => _isVoiceModeActive;
  bool get isDictating => _isDictating;

  DiffCompareScope get diffScope => _diffScope;
  bool get isSplitDiffMode => _isSplitDiffMode;

  List<InlineReviewComment> get allComments => List.unmodifiable(_inlineComments);
  List<InlineReviewComment> get pendingComments {
    final conv = activeConversation;
    final validTargetIds = <String>{
      for (final a in conv.artifacts) a.id,
      for (final d in conv.diffFiles) d.id,
    };
    return _inlineComments
        .where((c) => !c.isSubmitted && validTargetIds.contains(c.targetId))
        .toList(growable: false);
  }
  List<QuotedContextChip> get pendingQuotes => List.unmodifiable(_pendingQuotes);
  List<String> get pendingAttachments => List.unmodifiable(_pendingAttachments);
  int get composerFocusRequestCount => _composerFocusRequestCount;

  CommandPaletteCategory? get commandPaletteCategory => _commandPaletteCategory;
  bool get isCommandPaletteOpen => _commandPaletteCategory != null;

  bool get isFindBarOpen => _isFindBarOpen;
  String get findQuery => _findQuery;
  bool get findMatchCase => _findMatchCase;
  bool get findWholeWord => _findWholeWord;
  bool get findUseRegex => _findUseRegex;
  int get activeFindMatchIndex => _activeFindMatchIndex;
  String? get statusMessage => _statusMessage;

  AntigravityProject? projectById(String id) {
    for (final p in _projects) {
      if (p.id == id) {
        return p;
      }
    }
    return null;
  }

  AntigravityConversation? conversationById(String id) {
    for (final c in _conversations) {
      if (c.id == id) {
        return c;
      }
    }
    return null;
  }

  AntigravityArtifact? artifactById(String id, {AntigravityConversation? conversation}) {
    final conv = conversation ?? activeConversation;
    for (final a in conv.artifacts) {
      if (a.id == id) {
        return a;
      }
    }
    return null;
  }

  List<AntigravityConversation> conversationsForProject(String projectId) {
    return _conversations
        .where((c) => c.projectId == projectId && !c.isArchived)
        .toList(growable: false);
  }

  List<InlineReviewComment> commentsForTarget(String targetId) {
    return _inlineComments.where((c) => c.targetId == targetId).toList(growable: false);
  }

  int pendingCommentCountForTarget(String targetId) {
    return _inlineComments.where((c) => c.targetId == targetId && !c.isSubmitted).length;
  }

  /// Build all `@` mention candidates for the active project + conversation (`S06`, docs: `at-mentions`).
  List<MentionItem> mentionCandidates(String query) {
    final q = query.trim().toLowerCase();
    final items = <MentionItem>[];

    // Bare `@` lists ONLY the `Rules` and `Conversation` Browse categories (docs: at-mentions).
    if (q.isEmpty) {
      return const [
        MentionItem(
          id: "rule_browse",
          label: "Rules",
          subtitle: "Browse rules",
          kind: MentionItemKind.rule,
        ),
        MentionItem(
          id: "conv_browse",
          label: "Conversation",
          subtitle: "Reference a past conversation",
          kind: MentionItemKind.conversation,
        ),
      ];
    }

    // Scoped `@rules:` sub-menu lists all workspace & global rules (including manual-trigger rules).
    if (q.startsWith("rules:")) {
      final sub = q.substring("rules:".length).trim();
      for (final item in AntigravitySeedData.staticRulesAndPlugins) {
        if (item.kind != MentionItemKind.rule || item.id == "rule_browse") {
          continue;
        }
        if (sub.isEmpty || _fuzzyMatches(item.label, sub) || _fuzzyMatches(item.subtitle, sub)) {
          items.add(item);
        }
      }
      return items;
    }

    // Scoped `@conversation:` sub-menu searches past conversations by title AND message content.
    if (q.startsWith("conversation:")) {
      final sub = q.substring("conversation:".length).trim();
      for (final conv in _conversations) {
        if (conv.id == _activeConversationId || conv.isArchived) {
          continue;
        }
        final matchesBody = sub.isNotEmpty &&
            conv.turns.any((t) => t.markdownText.toLowerCase().contains(sub));
        if (sub.isEmpty || _fuzzyMatches(conv.title, sub) || matchesBody) {
          items.add(
            MentionItem(
              id: "conv_${conv.id}",
              label: conv.title,
              subtitle: projectById(conv.projectId)?.name ?? "",
              kind: MentionItemKind.conversation,
              path: conv.id,
            ),
          );
        }
      }
      return items;
    }

    // General fuzzy search (`S06`): Browse (`Rules`, `Conversation`), Plugins, Files, Artifacts.
    if (_fuzzyMatches("rules", q)) {
      items.add(
        const MentionItem(
          id: "rule_browse",
          label: "Rules",
          subtitle: "Browse rules",
          kind: MentionItemKind.rule,
        ),
      );
    }
    if (_fuzzyMatches("conversation", q)) {
      items.add(
        const MentionItem(
          id: "conv_browse",
          label: "Conversation",
          subtitle: "Reference a past conversation",
          kind: MentionItemKind.conversation,
        ),
      );
    }

    // Plugins match both label and description (e.g. `Firebase` matching `ru` in `run` in `S06`).
    for (final item in AntigravitySeedData.staticRulesAndPlugins) {
      if (item.kind == MentionItemKind.plugin &&
          (_fuzzyMatches(item.label, q) || _fuzzyMatches(item.subtitle, q))) {
        items.add(item);
      }
    }

    // Project files & folders ranked by filename relevance (prefix > filename fuzzy > path-only).
    final matchedFiles = <({ProjectFile file, int rank})>[];
    for (final file in activeProject.files) {
      final lowerName = file.name.toLowerCase();
      if (lowerName.startsWith(q)) {
        matchedFiles.add((file: file, rank: 0));
      } else if (_fuzzyMatches(file.name, q)) {
        matchedFiles.add((file: file, rank: 1));
      } else if (_fuzzyMatches(file.path, q)) {
        matchedFiles.add((file: file, rank: 2));
      }
    }
    matchedFiles.sort((a, b) => a.rank.compareTo(b.rank));
    for (final entry in matchedFiles) {
      final file = entry.file;
      items.add(
        MentionItem(
          id: "file_${file.path}",
          label: file.name,
          subtitle: file.directory == "." ? activeProject.name : file.directory,
          kind: file.isFolder ? MentionItemKind.folder : MentionItemKind.file,
          path: file.path,
        ),
      );
    }

    // Current-conversation artifacts.
    for (final artifact in activeConversation.artifacts) {
      if (_fuzzyMatches(artifact.title, q)) {
        items.add(
          MentionItem(
            id: "art_${artifact.id}",
            label: artifact.title,
            subtitle: "Artifact",
            kind: MentionItemKind.artifact,
            path: artifact.id,
          ),
        );
      }
    }

    return items;
  }

  /// Filter `/` slash commands by query.
  List<SlashCommandItem> slashCommandCandidates(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return AntigravitySeedData.slashCommands;
    }
    return AntigravitySeedData.slashCommands
        .where((c) => _fuzzyMatches(c.name, q) || c.description.toLowerCase().contains(q))
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Navigation & Projects
  // ---------------------------------------------------------------------------

  void selectConversation(String conversationId, {bool recordHistory = true}) {
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index == -1) {
      return;
    }
    _activeConversationId = conversationId;
    if (_conversations[index].hasUnread) {
      _conversations[index] = _conversations[index].copyWith(hasUnread: false);
    }

    if (recordHistory) {
      if (_historyIndex < _history.length - 1) {
        _history.removeRange(_historyIndex + 1, _history.length);
      }
      if (_history.isEmpty || _history.last != conversationId) {
        _history.add(conversationId);
        _historyIndex = _history.length - 1;
      }
    }

    // Sync side panel tabs to the newly selected conversation's primary artifact if open
    _sidePanelTabs.clear();
    _activeSidePanelTabId = null;
    if (activeConversation.artifacts.isNotEmpty) {
      final primary = activeConversation.artifacts.first;
      _sidePanelTabs.add(
        SidePanelTab(
          id: "tab_${primary.id}",
          kind: SidePanelTabKind.artifact,
          title: primary.title,
          artifactId: primary.id,
        ),
      );
      _activeSidePanelTabId = _sidePanelTabs.first.id;
      _isSidePanelOpen = true;
      _isOverviewPanelOpen = false;
    } else {
      _isSidePanelOpen = false;
      _isSidePanelMaximized = false;
    }
    notifyListeners();
  }

  void goBack() {
    if (!canGoBack) {
      return;
    }
    _historyIndex--;
    selectConversation(_history[_historyIndex], recordHistory: false);
  }

  void goForward() {
    if (!canGoForward) {
      return;
    }
    _historyIndex++;
    selectConversation(_history[_historyIndex], recordHistory: false);
  }

  void selectAdjacentConversation({required bool next}) {
    final visible = _conversations.where((c) => !c.isArchived).toList(growable: false);
    if (visible.isEmpty) {
      return;
    }
    final idx = visible.indexWhere((c) => c.id == _activeConversationId);
    final nextIdx = next ? (idx + 1) % visible.length : (idx - 1 + visible.length) % visible.length;
    selectConversation(visible[nextIdx].id);
  }

  void toggleProjectExpanded(String projectId) {
    final idx = _projects.indexWhere((p) => p.id == projectId);
    if (idx == -1) {
      return;
    }
    _projects[idx] = _projects[idx].copyWith(isExpanded: !_projects[idx].isExpanded);
    notifyListeners();
  }

  void createNewConversation({String? projectId}) {
    final targetProjectId = projectId ?? activeProject.id;
    final project = projectById(targetProjectId) ?? _projects.first;
    final id = "conv_new_${_idCounter++}";
    final conv = AntigravityConversation(
      id: id,
      projectId: project.id,
      title: "New Conversation",
      branchName: project.defaultBranch,
      updatedAgo: "now",
      turns: const [],
      artifacts: const [],
    );
    _conversations.insert(0, conv);
    selectConversation(id);
  }

  void togglePinConversation(String conversationId) {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx == -1) {
      return;
    }
    _conversations[idx] = _conversations[idx].copyWith(isPinned: !_conversations[idx].isPinned);
    notifyListeners();
  }

  void archiveConversation(String conversationId) {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx == -1) {
      return;
    }
    _conversations[idx] = _conversations[idx].copyWith(isArchived: true);
    if (_activeConversationId == conversationId) {
      final fallback = _conversations.where((c) => !c.isArchived).firstOrNull;
      if (fallback != null) {
        selectConversation(fallback.id);
        return;
      }
    }
    notifyListeners();
  }

  /// Fork a conversation at a given turn (`C01`).
  void forkConversation({
    required String sourceConversationId,
    required String upToTurnId,
    required bool newGitWorktree,
  }) {
    final source = conversationById(sourceConversationId);
    if (source == null) {
      return;
    }
    final turnIdx = source.turns.indexWhere((t) => t.id == upToTurnId);
    final slicedTurns =
        turnIdx == -1 ? List<ConversationTurn>.from(source.turns) : source.turns.sublist(0, turnIdx + 1);
    final forkId = "conv_fork_${_idCounter++}";
    final branchSuffix = newGitWorktree ? "${source.branchName}-worktree" : source.branchName;
    final forked = AntigravityConversation(
      id: forkId,
      projectId: source.projectId,
      title: source.title,
      branchName: branchSuffix,
      updatedAgo: "now",
      turns: slicedTurns,
      artifacts: List<AntigravityArtifact>.from(source.artifacts),
      forkedFromTitle: source.title,
      diffFiles: List<ReviewDiffFile>.from(source.diffFiles),
    );
    _conversations.insert(0, forked);
    _setStatus(
      newGitWorktree ? "Forked into new Git worktree ($branchSuffix)" : "Forked in current folder",
    );
    selectConversation(forkId);
  }

  // ---------------------------------------------------------------------------
  // Layout, Split View & Side Panel Tabs
  // ---------------------------------------------------------------------------

  void toggleSidebar() {
    _isSidebarOpen = !_isSidebarOpen;
    notifyListeners();
  }

  void toggleOverviewPanel() {
    _isOverviewPanelOpen = !_isOverviewPanelOpen;
    if (_isOverviewPanelOpen && _isSidePanelOpen) {
      _isSidePanelOpen = false;
      _isSidePanelMaximized = false;
    }
    notifyListeners();
  }

  void toggleOverviewSection(String sectionName) {
    if (_visibleOverviewSections.contains(sectionName)) {
      _visibleOverviewSections.remove(sectionName);
    } else {
      _visibleOverviewSections.add(sectionName);
    }
    notifyListeners();
  }

  void toggleSidePanel() {
    if (_isSidePanelOpen) {
      _isSidePanelOpen = false;
      _isSidePanelMaximized = false;
    } else {
      _isSidePanelOpen = true;
      _isOverviewPanelOpen = false;
      if (_sidePanelTabs.isEmpty) {
        openNewTab();
        return;
      }
    }
    notifyListeners();
  }

  void toggleMaximizeSidePanel() {
    if (!_isSidePanelOpen) {
      _isSidePanelOpen = true;
      if (_sidePanelTabs.isEmpty) {
        openNewTab();
      }
    }
    _isSidePanelMaximized = !_isSidePanelMaximized;
    notifyListeners();
  }

  void toggleArtifactOutlineRail() {
    _showArtifactOutlineRail = !_showArtifactOutlineRail;
    notifyListeners();
  }

  void toggleReviewFileSidebar() {
    _showReviewFileSidebar = !_showReviewFileSidebar;
    notifyListeners();
  }

  void openSplitView({required bool horizontal, String? conversationId}) {
    _isSplitHorizontal = horizontal;
    if (conversationId != null) {
      _splitConversationId = conversationId;
    } else {
      final other = _conversations.where((c) => c.id != _activeConversationId && !c.isArchived).firstOrNull;
      _splitConversationId = other?.id ?? _activeConversationId;
    }
    notifyListeners();
  }

  void closeSplitView() {
    _splitConversationId = null;
    notifyListeners();
  }

  void openArtifactTab(String artifactId) {
    final artifact = artifactById(artifactId);
    if (artifact == null) {
      return;
    }
    final tabId = "tab_$artifactId";
    _openOrFocusTab(
      SidePanelTab(
        id: tabId,
        kind: SidePanelTabKind.artifact,
        title: artifact.title,
        artifactId: artifact.id,
      ),
    );
  }

  void openReviewTab() {
    _openOrFocusTab(
      const SidePanelTab(
        id: "tab_review",
        kind: SidePanelTabKind.review,
        title: "Review",
      ),
    );
  }

  void openFileTab(String filePath, {bool isPreview = false}) {
    final fileName = filePath.split("/").last;
    _openOrFocusTab(
      SidePanelTab(
        id: "tab_file_$filePath",
        kind: SidePanelTabKind.file,
        title: fileName,
        filePath: filePath,
        isPreview: isPreview,
      ),
    );
  }

  void openTerminalTab() {
    final id = "tab_terminal_${_idCounter++}";
    _openOrFocusTab(
      SidePanelTab(
        id: id,
        kind: SidePanelTabKind.terminal,
        title: "Terminal",
      ),
    );
  }

  void openBrowserTab({String url = "https://antigravity.google"}) {
    _openOrFocusTab(
      SidePanelTab(
        id: "tab_browser",
        kind: SidePanelTabKind.browser,
        title: "Google Antigravity — Gemini...",
        browserUrl: url,
      ),
    );
  }

  void openNewTab() {
    final id = "tab_new_${_idCounter++}";
    _openOrFocusTab(
      SidePanelTab(
        id: id,
        kind: SidePanelTabKind.newTab,
        title: "New Tab",
      ),
    );
  }

  void _openOrFocusTab(SidePanelTab tab) {
    final existingIdx = _sidePanelTabs.indexWhere((t) => t.id == tab.id);
    if (existingIdx != -1) {
      _activeSidePanelTabId = _sidePanelTabs[existingIdx].id;
    } else {
      _sidePanelTabs.add(tab);
      _activeSidePanelTabId = tab.id;
    }
    _isSidePanelOpen = true;
    _isOverviewPanelOpen = false;
    notifyListeners();
  }

  void selectSidePanelTab(String tabId) {
    if (_sidePanelTabs.any((t) => t.id == tabId)) {
      _activeSidePanelTabId = tabId;
      notifyListeners();
    }
  }

  void cycleSidePanelTab({required bool next}) {
    if (_sidePanelTabs.length <= 1) {
      return;
    }
    final idx = _sidePanelTabs.indexWhere((t) => t.id == _activeSidePanelTabId);
    final nextIdx =
        next ? (idx + 1) % _sidePanelTabs.length : (idx - 1 + _sidePanelTabs.length) % _sidePanelTabs.length;
    _activeSidePanelTabId = _sidePanelTabs[nextIdx].id;
    notifyListeners();
  }

  void closeSidePanelTab(String tabId) {
    final idx = _sidePanelTabs.indexWhere((t) => t.id == tabId);
    if (idx == -1) {
      return;
    }
    final removed = _sidePanelTabs.removeAt(idx);
    _closedTabsStack.add(removed);
    if (_sidePanelTabs.isEmpty) {
      _activeSidePanelTabId = null;
      _isSidePanelOpen = false;
      _isSidePanelMaximized = false;
    } else if (_activeSidePanelTabId == tabId) {
      final newIdx = idx.clamp(0, _sidePanelTabs.length - 1);
      _activeSidePanelTabId = _sidePanelTabs[newIdx].id;
    }
    notifyListeners();
  }

  void reopenLastClosedTab() {
    if (_closedTabsStack.isEmpty) {
      return;
    }
    final tab = _closedTabsStack.removeLast();
    _openOrFocusTab(tab);
  }

  // ---------------------------------------------------------------------------
  // Composer Model, Permissions, Quotes & Attachments
  // ---------------------------------------------------------------------------

  void setModel(AntigravityModel model, {ReasoningEffort? effort}) {
    _selectedModel = model;
    if (effort != null) {
      _reasoningEffort = effort;
    }
    notifyListeners();
  }

  void setReasoningEffort(ReasoningEffort effort) {
    _reasoningEffort = effort;
    notifyListeners();
  }

  void setPermissionPreset(PermissionPreset preset) {
    _permissionPreset = preset;
    notifyListeners();
  }

  void toggleVoiceMode() {
    _isVoiceModeActive = !_isVoiceModeActive;
    notifyListeners();
  }

  void toggleDictation() {
    _isDictating = !_isDictating;
    notifyListeners();
  }

  void requestComposerFocus() {
    _composerFocusRequestCount++;
    notifyListeners();
  }

  void addQuotedContext({required String sourceLabel, required String quotedText}) {
    final trimmed = quotedText.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _pendingQuotes.add(
      QuotedContextChip(
        id: "quote_${_idCounter++}",
        sourceLabel: sourceLabel,
        quotedText: trimmed,
      ),
    );
    _composerFocusRequestCount++;
    notifyListeners();
  }

  void removeQuotedContext(String quoteId) {
    _pendingQuotes.removeWhere((q) => q.id == quoteId);
    notifyListeners();
  }

  void addAttachment(String filename) {
    if (!_pendingAttachments.contains(filename)) {
      _pendingAttachments.add(filename);
      notifyListeners();
    }
  }

  void removeAttachment(String filename) {
    _pendingAttachments.remove(filename);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Inline Artifact & Review Diff Comments (`S10`, `S11`, `S16`)
  // ---------------------------------------------------------------------------

  InlineReviewComment addInlineComment({
    required String targetId,
    required String targetTitle,
    required String lineLabel,
    required String anchorNodeId,
    required int startOffset,
    required int endOffset,
    required String quotedExcerpt,
    required String body,
  }) {
    final comment = InlineReviewComment(
      id: "comment_${_idCounter++}",
      targetId: targetId,
      targetTitle: targetTitle,
      lineLabel: lineLabel,
      anchorNodeId: anchorNodeId,
      startOffset: startOffset,
      endOffset: endOffset,
      quotedExcerpt: quotedExcerpt,
      body: body.trim(),
      createdAt: DateTime.now(),
    );
    _inlineComments.add(comment);
    notifyListeners();
    return comment;
  }

  void updateInlineComment(String commentId, String newBody) {
    final idx = _inlineComments.indexWhere((c) => c.id == commentId);
    if (idx == -1) {
      return;
    }
    _inlineComments[idx] = _inlineComments[idx].copyWith(body: newBody.trim());
    notifyListeners();
  }

  void deleteInlineComment(String commentId) {
    _inlineComments.removeWhere((c) => c.id == commentId);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Prompt Submission & Proceed Approval Workflow (`S03`, `S12`)
  // ---------------------------------------------------------------------------

  void submitPrompt({
    required String text,
    List<PromptChip> commandChips = const [],
    List<PromptChip> mentionChips = const [],
    List<PromptInlineSegment> inlineSegments = const [],
  }) {
    final trimmed = text.trim();
    final submittedComments = pendingComments;
    if (trimmed.isEmpty &&
        commandChips.isEmpty &&
        mentionChips.isEmpty &&
        submittedComments.isEmpty &&
        _pendingQuotes.isEmpty) {
      return;
    }

    final convIdx = _conversations.indexWhere((c) => c.id == _activeConversationId);
    if (convIdx == -1) {
      return;
    }
    final conv = _conversations[convIdx];

    // Mark pending comments as submitted
    for (var i = 0; i < _inlineComments.length; i++) {
      if (!_inlineComments[i].isSubmitted) {
        _inlineComments[i] = _inlineComments[i].copyWith(isSubmitted: true);
      }
    }
    final attachedQuotes = List<QuotedContextChip>.from(_pendingQuotes);
    _pendingQuotes.clear();
    _pendingAttachments.clear();

    final hasPlanCommand = commandChips.any((c) => c.label == "plan");
    final hasBrowserCommand = commandChips.any((c) => c.label == "browser");

    final userTurn = ConversationTurn(
      id: "turn_u_${_idCounter++}",
      isUser: true,
      markdownText: trimmed.isEmpty && commandChips.isEmpty && mentionChips.isEmpty
          ? "Please address the ${submittedComments.length} inline review ${submittedComments.length == 1 ? 'comment' : 'comments'}."
          : trimmed,
      commandChips: commandChips,
      mentionChips: mentionChips,
      inlineSegments: inlineSegments,
      quotedChips: attachedQuotes,
      timestampLabel: "just now",
    );

    final updatedTurns = List<ConversationTurn>.from(conv.turns)..add(userTurn);
    final updatedArtifacts = List<AntigravityArtifact>.from(conv.artifacts);
    var updatedTitle = conv.title;
    if (updatedTitle == "New Conversation" && trimmed.isNotEmpty) {
      updatedTitle = trimmed.length > 36 ? "${trimmed.substring(0, 36)}…" : trimmed;
    }

    if (hasPlanCommand) {
      final newPlanId = "art_plan_${_idCounter++}";
      final planArtifact = AntigravityArtifact(
        id: newPlanId,
        kind: ArtifactKind.implementationPlan,
        title: "Implementation Plan",
        summary: "Structured implementation plan for: ${trimmed.isEmpty ? 'requested changes' : trimmed}",
        awaitingApproval: true,
        markdownContent:
            "# Implementation Plan\n\n## Goal Description\n\nImplement the requested task: **$trimmed**.\n\n## Proposed Changes\n\n- Update core module handlers and error handling.\n- Add focused automated tests covering success and edge cases.\n\n## Verification Plan\n\n- Run `npm test` and inspect Review Changes diff.\n",
      );
      updatedArtifacts.insert(0, planArtifact);
      updatedTurns.add(
        ConversationTurn(
          id: "turn_a_${_idCounter++}",
          isUser: false,
          workedForLabel: "Worked for 18s",
          workSteps: const [
            AgentWorkStep(
              title: "Explored project workspace",
              detail: "Analyzed source files, conventions, and test suite",
              durationLabel: "8s",
            ),
            AgentWorkStep(
              title: "Drafted Implementation Plan",
              detail: "Prepared reviewable plan artifact awaiting your approval",
              durationLabel: "10s",
            ),
          ],
          markdownText:
              "I have drafted an [implementation plan](artifact://$newPlanId) for this task. Highlight any passage to leave inline comments, or click **Proceed** to execute.",
          artifactCardId: newPlanId,
          timestampLabel: "just now",
        ),
      );
      _conversations[convIdx] = conv.copyWith(
        title: updatedTitle,
        updatedAgo: "now",
        turns: updatedTurns,
        artifacts: updatedArtifacts,
      );
      openArtifactTab(newPlanId);
      return;
    }

    if (hasBrowserCommand) {
      updatedTurns.add(
        ConversationTurn(
          id: "turn_a_${_idCounter++}",
          isUser: false,
          workedForLabel: "Worked for 9s",
          markdownText:
              "Opened the target page in the built-in browser side panel and verified zero console errors.",
          timestampLabel: "just now",
        ),
      );
      _conversations[convIdx] = conv.copyWith(
        title: updatedTitle,
        updatedAgo: "now",
        turns: updatedTurns,
      );
      openBrowserTab();
      return;
    }

    // Standard deterministic reply acknowledging mentions, quotes, and inline comments
    final buffer = StringBuffer();
    if (submittedComments.isNotEmpty) {
      buffer.writeln(
        "Applied feedback from your **${submittedComments.length} inline ${submittedComments.length == 1 ? 'comment' : 'comments'}**:",
      );
      for (final c in submittedComments) {
        buffer.writeln("- `${c.lineLabel}` (${c.targetTitle}): ${c.body}");
      }
      buffer.writeln();
    }
    if (mentionChips.isNotEmpty) {
      final names = mentionChips.map((m) => "`${m.label}`").join(", ");
      buffer
        ..writeln("Reviewed context from $names.")
        ..writeln();
    }
    if (attachedQuotes.isNotEmpty) {
      final firstQuote = attachedQuotes.first;
      final source = firstQuote.sourceLabel.trim();
      final quoteLower = firstQuote.quotedText.toLowerCase();
      final promptLower = trimmed.toLowerCase();
      if (quoteLower.contains("400") && (promptLower.contains("https") || promptLower.contains("url"))) {
        buffer.write(
          "Updated `POST /` in [bookmarks.js](file://src/routes/bookmarks.js) to return `400` when `url` is missing or lacks `https://`. Added a unit test in [bookmarks.test.js](file://test/bookmarks.test.js).",
        );
      } else {
        buffer
          ..writeln(
            source.isEmpty
                ? "Regarding your quoted selection:"
                : "Regarding your quoted selection (`$source`):",
          )
          ..writeln()
          ..write(
            "Updated the implementation with ${_selectedModel.displayName} (${_reasoningEffort.label}) under **${_permissionPreset.label}** permissions. All unit tests pass (`5 / 5`).",
          );
      }
    } else {
      buffer.write(
        "Updated the implementation with ${_selectedModel.displayName} (${_reasoningEffort.label}) under **${_permissionPreset.label}** permissions. All unit tests pass (`5 / 5`).",
      );
    }

    updatedTurns.add(
      ConversationTurn(
        id: "turn_a_${_idCounter++}",
        isUser: false,
        workedForLabel: "Worked for 11s",
        workSteps: [
          AgentWorkStep(
            title: "Inspected workspace files",
            detail: "Checked active routes, conventions, and test setup with ${_selectedModel.displayName}",
            durationLabel: "3s",
          ),
          const AgentWorkStep(
            title: "Updated route handler & validation",
            detail: "Applied requested changes in src/routes/bookmarks.js",
            durationLabel: "5s",
          ),
          const AgentWorkStep(
            title: "Ran unit tests (5 / 5 passed)",
            detail: "Verified success and 404 edge cases in test/bookmarks.test.js",
            durationLabel: "3s",
          ),
        ],
        markdownText: buffer.toString(),
        timestampLabel: "just now",
      ),
    );

    _conversations[convIdx] = conv.copyWith(
      title: updatedTitle,
      updatedAgo: "now",
      turns: updatedTurns,
      artifacts: updatedArtifacts,
    );
    notifyListeners();
  }

  /// Rewinds a conversation back to its first [turnCount] turns.
  void rewindConversationToTurnCount(String conversationId, int turnCount) {
    final convIdx = _conversations.indexWhere((c) => c.id == conversationId);
    if (convIdx == -1) {
      return;
    }
    final conv = _conversations[convIdx];
    final clamped = turnCount.clamp(0, conv.turns.length);
    if (clamped == conv.turns.length) {
      return;
    }
    _conversations[convIdx] = conv.copyWith(
      turns: conv.turns.sublist(0, clamped),
    );
    notifyListeners();
  }

  /// Restores a conversation, its pending inline comments, and its side-panel artifact tab
  /// back to the initial seed state (used for clean deterministic demo loop rewinds).
  void restoreInitialConversationSeed(String conversationId) {
    final seedConvs = AntigravitySeedData.createInitialConversations();
    final seedIdx = seedConvs.indexWhere((c) => c.id == conversationId);
    final convIdx = _conversations.indexWhere((c) => c.id == conversationId);
    if (seedIdx == -1 || convIdx == -1) {
      return;
    }
    final seedConv = seedConvs[seedIdx];
    _conversations[convIdx] = seedConv;
    _inlineComments.clear();
    _pendingQuotes.clear();
    _pendingAttachments.clear();
    _sidePanelTabs.clear();
    if (seedConv.artifacts.isNotEmpty) {
      final firstArtifact = seedConv.artifacts.first;
      _sidePanelTabs.add(
        SidePanelTab(
          id: "tab_${firstArtifact.id}",
          kind: SidePanelTabKind.artifact,
          title: firstArtifact.title,
          artifactId: firstArtifact.id,
        ),
      );
      _activeSidePanelTabId = _sidePanelTabs.first.id;
      _isSidePanelOpen = true;
    }
    notifyListeners();
  }

  /// Execute the blue `Proceed Ctrl+↵` CTA on a pending Implementation Plan (`S03`, `S12`, `S13`).
  void proceedWithArtifact(String artifactId) {
    final convIdx = _conversations.indexWhere((c) => c.id == _activeConversationId);
    if (convIdx == -1) {
      return;
    }
    final conv = _conversations[convIdx];
    final artIdx = conv.artifacts.indexWhere((a) => a.id == artifactId);
    if (artIdx == -1) {
      return;
    }

    final submittedComments = pendingComments;
    for (var i = 0; i < _inlineComments.length; i++) {
      if (!_inlineComments[i].isSubmitted) {
        _inlineComments[i] = _inlineComments[i].copyWith(isSubmitted: true);
      }
    }

    final updatedArtifacts = List<AntigravityArtifact>.from(conv.artifacts);
    updatedArtifacts[artIdx] = updatedArtifacts[artIdx].copyWith(
      awaitingApproval: false,
      isApproved: true,
    );

    // Create or update Walkthrough artifact
    final existingWalkthroughIdx = updatedArtifacts.indexWhere((a) => a.kind == ArtifactKind.walkthrough);
    final walkthroughId =
        existingWalkthroughIdx == -1 ? "art_walkthrough_${_idCounter++}" : updatedArtifacts[existingWalkthroughIdx].id;
    final walkthrough = AntigravityArtifact(
      id: walkthroughId,
      kind: ArtifactKind.walkthrough,
      title: "Walkthrough",
      summary: "Walkthrough of the GET /v1/bookmarks/:id implementation and test verification.",
      markdownContent: AntigravitySeedData.createCompletedWalkthroughMarkdown(
        addressedComments: submittedComments,
      ),
      updatedAtLabel: "just now",
    );
    if (existingWalkthroughIdx == -1) {
      updatedArtifacts.insert(0, walkthrough);
    } else {
      updatedArtifacts[existingWalkthroughIdx] = walkthrough;
    }

    final updatedTurns = List<ConversationTurn>.from(conv.turns)
      ..add(
        ConversationTurn(
          id: "turn_proceed_${_idCounter++}",
          isUser: false,
          proceededArtifactId: artifactId,
          proceededCommentCount: submittedComments.length,
          workedForLabel: "Worked for 27s",
          workSteps: const [
            AgentWorkStep(
              title: "Edited src/routes/bookmarks.js (+10 -0)",
              detail: "Added GET /:id prepared query scoped by id and user_id",
              durationLabel: "9s",
            ),
            AgentWorkStep(
              title: "Edited test/bookmarks.test.js (+20 -0)",
              detail: "Added 200, 404, and non-numeric ID test cases",
              durationLabel: "10s",
            ),
            AgentWorkStep(
              title: "Ran npm test",
              detail: "tests 5 | pass 5 | fail 0",
              durationLabel: "8s",
            ),
          ],
          markdownText:
              "Implementing `GET /v1/bookmarks/:id` in [bookmarks.js](file://src/routes/bookmarks.js), updating [README.md](file://README.md), and adding tests in [bookmarks.test.js](file://test/bookmarks.test.js).\n\nThe endpoint and tests are verified — see the [walkthrough](artifact://$walkthroughId) for details.",
          artifactCardId: walkthroughId,
          filesChangedCount: 3,
          linesAdded: 38,
          linesRemoved: 0,
          timestampLabel: "just now",
        ),
      );

    _conversations[convIdx] = conv.copyWith(
      updatedAgo: "now",
      turns: updatedTurns,
      artifacts: updatedArtifacts,
      diffFiles: conv.diffFiles.isEmpty ? AntigravitySeedData.createInitialBookmarksDiffs() : conv.diffFiles,
    );

    openArtifactTab(walkthroughId);
  }

  /// Update markdown content of an artifact (supports live editing in SuperEditor!).
  void updateArtifactMarkdown(String artifactId, String newMarkdown) {
    final convIdx = _conversations.indexWhere((c) => c.id == _activeConversationId);
    if (convIdx == -1) {
      return;
    }
    final conv = _conversations[convIdx];
    final artIdx = conv.artifacts.indexWhere((a) => a.id == artifactId);
    if (artIdx == -1) {
      return;
    }
    final updatedArtifacts = List<AntigravityArtifact>.from(conv.artifacts);
    updatedArtifacts[artIdx] = updatedArtifacts[artIdx].copyWith(markdownContent: newMarkdown);
    _conversations[convIdx] = conv.copyWith(artifacts: updatedArtifacts);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Review Diff Actions (`S15`, `S16`)
  // ---------------------------------------------------------------------------

  void setDiffScope(DiffCompareScope scope) {
    _diffScope = scope;
    notifyListeners();
  }

  void toggleSplitDiffMode() {
    _isSplitDiffMode = !_isSplitDiffMode;
    notifyListeners();
  }

  void toggleStageFile(String diffFileId) {
    final convIdx = _conversations.indexWhere((c) => c.id == _activeConversationId);
    if (convIdx == -1) {
      return;
    }
    final conv = _conversations[convIdx];
    final updated = conv.diffFiles
        .map((f) => f.id == diffFileId ? f.copyWith(isStaged: !f.isStaged) : f)
        .toList(growable: false);
    _conversations[convIdx] = conv.copyWith(diffFiles: updated);
    notifyListeners();
  }

  void expandHiddenDiffHunk(String diffFileId, int lineIndex) {
    final convIdx = _conversations.indexWhere((c) => c.id == _activeConversationId);
    if (convIdx == -1) {
      return;
    }
    final conv = _conversations[convIdx];
    final updated = conv.diffFiles.map((f) {
      if (f.id != diffFileId) {
        return f;
      }
      final nextExpanded = Set<int>.from(f.expandedHiddenHunks)..add(lineIndex);
      return f.copyWith(expandedHiddenHunks: nextExpanded);
    }).toList(growable: false);
    _conversations[convIdx] = conv.copyWith(diffFiles: updated);
    notifyListeners();
  }

  void commitChanges({required String message, required bool includeUnstaged}) {
    final convIdx = _conversations.indexWhere((c) => c.id == _activeConversationId);
    if (convIdx == -1) {
      return;
    }
    final conv = _conversations[convIdx];
    final remaining = includeUnstaged
        ? const <ReviewDiffFile>[]
        : conv.diffFiles.where((f) => !f.isStaged).toList(growable: false);
    final committedCount = conv.diffFiles.length - remaining.length;
    _conversations[convIdx] = conv.copyWith(diffFiles: remaining);
    final commitTitle = message.trim().isEmpty ? "Add GET /v1/bookmarks/:id endpoint" : message.trim();
    _setStatus("Committed $committedCount ${committedCount == 1 ? 'file' : 'files'}: $commitTitle");
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Command Palette & Find Bar (`S17`, `S18`)
  // ---------------------------------------------------------------------------

  void openCommandPalette(CommandPaletteCategory category) {
    _commandPaletteCategory = category;
    notifyListeners();
  }

  void closeCommandPalette() {
    if (_commandPaletteCategory == null) {
      return;
    }
    _commandPaletteCategory = null;
    notifyListeners();
  }

  void openFindBar() {
    _isFindBarOpen = true;
    notifyListeners();
  }

  void closeFindBar() {
    if (!_isFindBarOpen) {
      return;
    }
    _isFindBarOpen = false;
    _findQuery = "";
    _activeFindMatchIndex = 0;
    notifyListeners();
  }

  void updateFindQuery(String query) {
    _findQuery = query;
    _activeFindMatchIndex = 0;
    notifyListeners();
  }

  void toggleFindMatchCase() {
    _findMatchCase = !_findMatchCase;
    _activeFindMatchIndex = 0;
    notifyListeners();
  }

  void toggleFindWholeWord() {
    _findWholeWord = !_findWholeWord;
    _activeFindMatchIndex = 0;
    notifyListeners();
  }

  void toggleFindUseRegex() {
    _findUseRegex = !_findUseRegex;
    _activeFindMatchIndex = 0;
    notifyListeners();
  }

  void stepFindMatch({required bool next, required int totalMatches}) {
    if (totalMatches <= 0) {
      return;
    }
    _activeFindMatchIndex =
        next ? (_activeFindMatchIndex + 1) % totalMatches : (_activeFindMatchIndex - 1 + totalMatches) % totalMatches;
    notifyListeners();
  }

  void showTransientStatus(String message) {
    _setStatus(message);
    notifyListeners();
  }

  void clearStatus() {
    if (_statusMessage == null) {
      return;
    }
    _statusMessage = null;
    notifyListeners();
  }

  void _setStatus(String message) {
    _statusMessage = message;
  }
}
