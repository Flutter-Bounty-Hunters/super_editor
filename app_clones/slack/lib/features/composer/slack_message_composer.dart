import "dart:async";

import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/domain/slack_seed_data.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/infrastructure/editor/components/slack_document_components.dart";
import "package:slack/infrastructure/editor/document/slack_attributions.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:slack/infrastructure/editor/slack_editor_commands.dart";
import "package:slack/infrastructure/editor/slack_keyboard_actions.dart";
import "package:slack/infrastructure/editor/slack_reactions.dart";
import "package:slack/infrastructure/editor/slack_stylesheet.dart";
import "package:slack/infrastructure/editor/slack_underlays.dart";
import "package:slack/infrastructure/overlays/slack_autocomplete_popover.dart";
import "package:slack/infrastructure/overlays/slack_emoji_picker.dart";
import "package:slack/infrastructure/overlays/slack_modals.dart";
import "package:slack/infrastructure/theme/slack_icons.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";
import "package:super_editor/super_editor.dart";

/// Mode for [SlackMessageComposer].
enum SlackComposerMode {
  channel,
  thread,
  inlineEdit,
}

/// Programmatic handle exposing the underlying `SuperEditor` primitives for tests & shortcuts.
class SlackComposerHandle {
  const SlackComposerHandle({
    required this.document,
    required this.composer,
    required this.editor,
    required this.focusNode,
    required this.documentLayoutKey,
    required this.attachTable,
    required this.sendNow,
    required this.toggleFormattingToolbar,
  });

  final MutableDocument document;
  final MutableDocumentComposer composer;
  final Editor editor;
  final FocusNode focusNode;
  final GlobalKey documentLayoutKey;
  final ValueChanged<SlackTableData> attachTable;
  final VoidCallback sendNow;
  final VoidCallback toggleFormattingToolbar;
}

/// Authentic Slack Desktop 4.53.304 `SuperEditor`-powered rich-text message composer (`S03`, `S04`, `S05`, `S13`).
///
/// Reused across Main Channel, Thread Side Panel, and Inline Message Editing.
class SlackMessageComposer extends StatefulWidget {
  const SlackMessageComposer({
    super.key,
    required this.controller,
    required this.placeholderText,
    required this.onSubmit,
    this.mode = SlackComposerMode.channel,
    this.channelId,
    this.initialDocument,
    this.initialShowToolbar = true,
    this.onCancelInlineEdit,
    this.onSchedule,
    this.onHandleReady,
    this.onOpenQuickSwitcher,
    this.onOpenShortcutsModal,
    this.onFocusChannelSearch,
  });

  final SlackWorkspaceController controller;
  final String placeholderText;
  final void Function(Document document, SlackComposerAttachments attachments) onSubmit;
  final SlackComposerMode mode;
  final String? channelId;
  final MutableDocument? initialDocument;
  final bool initialShowToolbar;
  final VoidCallback? onCancelInlineEdit;
  final void Function(
    Document document,
    SlackComposerAttachments attachments,
    DateTime scheduledFor,
    String label,
  )? onSchedule;
  final ValueChanged<SlackComposerHandle>? onHandleReady;
  final VoidCallback? onOpenQuickSwitcher;
  final VoidCallback? onOpenShortcutsModal;
  final VoidCallback? onFocusChannelSearch;

  @override
  State<SlackMessageComposer> createState() => _SlackMessageComposerState();
}

class _SlackMessageComposerState extends State<SlackMessageComposer> {
  final _composerLink = LayerLink();
  final _emojiLink = LayerLink();
  final _autocompletePortal = OverlayPortalController();
  final _emojiPortal = OverlayPortalController();
  final _editorFocusNode = FocusNode(debugLabel: "slack_composer_focus");
  final _editorScrollController = ScrollController();
  final GlobalKey _docLayoutKey = GlobalKey();

  late MutableDocument _document;
  late MutableDocumentComposer _composer;
  late Editor _editor;

  late bool _showFormattingToolbar;
  var _isExpandedHeight = false;
  var _isFocused = false;
  var _attachments = const SlackComposerAttachments();
  var _activeFormats = const SlackActiveFormats();
  var _hasContent = false;

  SlackAutocompleteTrigger? _activeTrigger;
  List<SlackAutocompleteItem> _autocompleteItems = const [];
  var _autocompleteIndex = 0;
  var _isLoadingDraft = false;

  @override
  void initState() {
    super.initState();
    _showFormattingToolbar = widget.initialShowToolbar;
    _initEditorFromInitialOrDraft();
    _editorFocusNode.addListener(_onFocusChanged);
    widget.controller.addListener(_onWorkspaceChanged);
    _notifyHandleReady();
    if (widget.mode == SlackComposerMode.inlineEdit || widget.mode == SlackComposerMode.thread) {
      final last = _document.last;
      if (last is TextNode) {
        _editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: last.id,
                nodePosition: TextNodePosition(offset: last.text.length),
              ),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _editorFocusNode.requestFocus();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant SlackMessageComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mode == SlackComposerMode.channel && oldWidget.channelId != widget.channelId) {
      // Persist draft for previous channel synchronously without notifying during build,
      // then refresh sidebar badges on the next frame.
      if (oldWidget.channelId != null) {
        widget.controller.saveDraft(
          channelId: oldWidget.channelId!,
          document: _document,
          attachments: _attachments,
          notify: false,
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            widget.controller.notifyDraftsChanged();
          }
        });
      }
      _loadChannelDraft(widget.channelId);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onWorkspaceChanged);
    _editorFocusNode.removeListener(_onFocusChanged);
    _composer.selectionNotifier.removeListener(_onEditorStateChanged);
    _composer.preferences.removeListener(_onEditorStateChanged);
    _document.removeListener(_onDocumentChanged);
    _editorFocusNode.dispose();
    _editorScrollController.dispose();
    _composer.dispose();
    _document.dispose();
    super.dispose();
  }

  void _initEditorFromInitialOrDraft() {
    final draft = widget.mode == SlackComposerMode.channel && widget.channelId != null
        ? widget.controller.draftForChannel(widget.channelId!)
        : null;

    if (widget.initialDocument != null) {
      _document = cloneSlackDocument(widget.initialDocument!);
    } else if (draft != null) {
      _document = parseSlackMrkdwn(
        draft.mrkdwnSource,
        usersByHandle: widget.controller.usersByHandle,
        channelsByName: widget.controller.channelsByName,
        currentUserId: widget.controller.currentUserId,
      );
      _attachments = draft.attachments;
    } else {
      _document = MutableDocument(
        nodes: [ParagraphNode(id: Editor.createNodeId(), text: AttributedText())],
      );
    }

    _composer = MutableDocumentComposer();
    _editor = createDefaultDocumentEditor(
      document: _document,
      composer: _composer,
    );
    _editor.reactionPipeline
      ..clear()
      ..add(UpdateComposerTextStylesReaction())
      ..addAll(
        buildSlackEditReactions(isMarkupMode: () => widget.controller.isMarkupMode),
      );

    _document.addListener(_onDocumentChanged);
    _composer.selectionNotifier.addListener(_onEditorStateChanged);
    _composer.preferences.addListener(_onEditorStateChanged);
    _recomputeState();
  }

  void _loadChannelDraft(String? channelId) {
    final draft = channelId != null ? widget.controller.draftForChannel(channelId) : null;
    final nextDoc = draft != null
        ? parseSlackMrkdwn(
            draft.mrkdwnSource,
            usersByHandle: widget.controller.usersByHandle,
            channelsByName: widget.controller.channelsByName,
            currentUserId: widget.controller.currentUserId,
          )
        : MutableDocument(
            nodes: [ParagraphNode(id: Editor.createNodeId(), text: AttributedText())],
          );

    _isLoadingDraft = true;
    try {
      _replaceDocumentContents(nextDoc);
      _attachments = draft?.attachments ?? const SlackComposerAttachments();
      _activeTrigger = null;
      _autocompleteItems = const [];
      _autocompleteIndex = 0;
      _activeFormats = SlackActiveFormats.compute(document: _document, composer: _composer);
      _hasContent = !isSlackDocumentEmpty(_document) || _attachments.isNotEmpty;
    } finally {
      _isLoadingDraft = false;
    }
  }

  void _replaceDocumentContents(MutableDocument nextDoc) {
    final requests = <EditRequest>[
      for (var i = _document.nodeCount - 1; i >= 0; i--)
        DeleteNodeRequest(nodeId: _document.getNodeAt(i)!.id),
    ];
    for (var i = 0; i < nextDoc.nodeCount; i++) {
      requests.add(InsertNodeAtIndexRequest(nodeIndex: i, newNode: nextDoc.getNodeAt(i)!));
    }
    final last = nextDoc.last;
    final endOffset = last is TextNode ? last.text.length : 0;
    requests.add(
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: last.id,
            nodePosition: TextNodePosition(offset: endOffset),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    );
    _editor.execute(requests);
  }

  void _notifyHandleReady() {
    widget.onHandleReady?.call(
      SlackComposerHandle(
        document: _document,
        composer: _composer,
        editor: _editor,
        focusNode: _editorFocusNode,
        documentLayoutKey: _docLayoutKey,
        attachTable: _attachTable,
        sendNow: _submitMessage,
        toggleFormattingToolbar: () =>
            setState(() => _showFormattingToolbar = !_showFormattingToolbar),
      ),
    );
  }

  void _onWorkspaceChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onFocusChanged() {
    if (!mounted) {
      return;
    }
    setState(() => _isFocused = _editorFocusNode.hasFocus);
  }

  void _onDocumentChanged(DocumentChangeLog log) {
    if (_isLoadingDraft) {
      return;
    }
    _recomputeState();
    _detectAutocompleteTrigger();
    if (widget.mode == SlackComposerMode.channel && widget.channelId != null) {
      widget.controller.saveDraft(
        channelId: widget.channelId!,
        document: _document,
        attachments: _attachments,
      );
    }
  }

  void _onEditorStateChanged() {
    if (_isLoadingDraft) {
      return;
    }
    _recomputeState();
    _detectAutocompleteTrigger();
  }

  void _recomputeState() {
    final nextFormats = SlackActiveFormats.compute(document: _document, composer: _composer);
    final nextHasContent = !isSlackDocumentEmpty(_document) || _attachments.isNotEmpty;
    if (!mounted || _isLoadingDraft) {
      return;
    }
    setState(() {
      _activeFormats = nextFormats;
      _hasContent = nextHasContent;
    });
  }

  void _clearComposer() {
    final freshId = Editor.createNodeId();
    final requests = <EditRequest>[
      for (var i = _document.nodeCount - 1; i >= 0; i--)
        DeleteNodeRequest(nodeId: _document.getNodeAt(i)!.id),
      InsertNodeAtIndexRequest(
        nodeIndex: 0,
        newNode: ParagraphNode(id: freshId, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: freshId,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ];
    _editor.execute(requests);
    _composer.preferences.clearStyles();
    setState(() {
      _attachments = const SlackComposerAttachments();
      _dismissAutocomplete();
    });
    _recomputeState();
  }

  void _submitMessage() {
    if (!_hasContent) {
      return;
    }
    final snapshotDoc = cloneSlackDocument(_document);
    final snapshotAttachments = _attachments;
    final plain = slackDocumentToPlainText(snapshotDoc).trim();

    // Special `/table` command opens the native Insert Table modal directly!
    if (plain == "/table") {
      _clearComposer();
      unawaited(_openInsertTableDialog());
      return;
    }

    if (widget.mode != SlackComposerMode.inlineEdit) {
      _clearComposer();
    }
    widget.onSubmit(snapshotDoc, snapshotAttachments);
  }

  void _attachTable(SlackTableData table) {
    setState(() {
      _attachments = _attachments.copyWith(tables: [..._attachments.tables, table]);
    });
    _recomputeState();
    if (widget.mode == SlackComposerMode.channel && widget.channelId != null) {
      widget.controller.saveDraft(
        channelId: widget.channelId!,
        document: _document,
        attachments: _attachments,
      );
    }
  }

  // --- Autocomplete Detection & Selection (`S06`, `S10`, `S11`, `C02`) ---

  void _detectAutocompleteTrigger() {
    final selection = _composer.selection;
    if (selection == null || !selection.isCollapsed) {
      _dismissAutocomplete();
      return;
    }
    final node = _document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      _dismissAutocomplete();
      return;
    }
    if (node is ParagraphNode &&
        node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
      _dismissAutocomplete();
      return;
    }
    final pos = selection.extent.nodePosition;
    if (pos is! TextNodePosition || pos.offset > node.text.length) {
      _dismissAutocomplete();
      return;
    }

    final beforeCaret = node.text.toPlainText().substring(0, pos.offset);

    // 1. Slash command at start of document (`/query`)
    if (_document.nodeCount == 1 && _document.first.id == node.id) {
      final slashMatch = RegExp(r"^/([a-zA-Z0-9_-]*)$").firstMatch(beforeCaret);
      if (slashMatch != null) {
        final q = slashMatch.group(1)!.toLowerCase();
        final namePrefix = <SlackSlashCommand>[];
        final nameContains = <SlackSlashCommand>[];
        final descMatches = <SlackSlashCommand>[];
        for (final c in slackSlashCommands) {
          final slug = c.name.substring(1).toLowerCase();
          if (q.isEmpty || slug.startsWith(q)) {
            namePrefix.add(c);
          } else if (slug.contains(q)) {
            nameContains.add(c);
          } else if (c.description.toLowerCase().contains(q)) {
            descMatches.add(c);
          }
        }
        final matches = [
          ...namePrefix,
          ...nameContains,
          ...descMatches,
        ].map(SlackAutocompleteItem.slash).toList(growable: false);
        _showAutocomplete(
          SlackAutocompleteTrigger(
            kind: SlackAutocompleteKind.slash,
            nodeId: node.id,
            startOffset: 0,
            endOffset: pos.offset,
            query: q,
          ),
          matches,
        );
        return;
      }
    }

    // 2. @mention (`@query`)
    final mentionMatch = RegExp(r"(?:^|(?<=\s))@([A-Za-z0-9._-]*)$").firstMatch(beforeCaret);
    if (mentionMatch != null) {
      final q = mentionMatch.group(1)!.toLowerCase();
      final items = <SlackAutocompleteItem>[
        for (final u in widget.controller.users)
          if (q.isEmpty ||
              u.displayName.toLowerCase().contains(q) ||
              u.handle.toLowerCase().contains(q))
            SlackAutocompleteItem.user(u),
        if (q.isEmpty || "channel".contains(q))
          const SlackAutocompleteItem.broadcast(
            handle: "channel",
            description: "Notify everyone in this channel",
          ),
        if (q.isEmpty || "here".contains(q))
          const SlackAutocompleteItem.broadcast(
            handle: "here",
            description: "Notify active members in this channel",
          ),
        if (q.isEmpty || "everyone".contains(q))
          const SlackAutocompleteItem.broadcast(
            handle: "everyone",
            description: "Notify everyone in the workspace",
          ),
      ];
      _showAutocomplete(
        SlackAutocompleteTrigger(
          kind: SlackAutocompleteKind.mention,
          nodeId: node.id,
          startOffset: mentionMatch.start,
          endOffset: pos.offset,
          query: q,
        ),
        items,
      );
      return;
    }

    // 3. #channel (`#query`) — at line start, wait for at least one query character so typing
    //    `# `, `## `, or `### ` headings doesn't flash a channel popover.
    final channelMatch = RegExp(r"(?:^|(?<=\s))#([A-Za-z0-9_-]*)$").firstMatch(beforeCaret);
    if (channelMatch != null && (channelMatch.start > 0 || channelMatch.group(1)!.isNotEmpty)) {
      final q = channelMatch.group(1)!.toLowerCase();
      // Don't hijack typing a 6-digit hex color
      if (!RegExp(r"^[0-9a-f]{6}$").hasMatch(q)) {
        final items = widget.controller.publicAndPrivateChannels
            .where((c) => q.isEmpty || c.name.toLowerCase().contains(q))
            .map(SlackAutocompleteItem.channel)
            .toList(growable: false);
        _showAutocomplete(
          SlackAutocompleteTrigger(
            kind: SlackAutocompleteKind.channel,
            nodeId: node.id,
            startOffset: channelMatch.start,
            endOffset: pos.offset,
            query: q,
          ),
          items,
        );
        return;
      }
    }

    // 4. :emoji (`:query`, ≥2 chars per Slack spec `S11`)
    final emojiMatch = RegExp(r"(?:^|(?<=\s)):([a-z0-9_+-]{2,})$").firstMatch(beforeCaret);
    if (emojiMatch != null) {
      final q = emojiMatch.group(1)!.toLowerCase();
      final prefixMatches = <SlackEmojiItem>[];
      final substringMatches = <SlackEmojiItem>[];
      final keywordMatches = <SlackEmojiItem>[];
      for (final e in slackEmojiCatalog) {
        final code = e.shortcode.toLowerCase();
        if (code.startsWith(q)) {
          prefixMatches.add(e);
        } else if (code.contains(q)) {
          substringMatches.add(e);
        } else if (e.keywords.any((k) => k.toLowerCase().contains(q))) {
          keywordMatches.add(e);
        }
      }
      final items = [...prefixMatches, ...substringMatches, ...keywordMatches]
          .take(8)
          .map(SlackAutocompleteItem.emoji)
          .toList(growable: false);
      _showAutocomplete(
        SlackAutocompleteTrigger(
          kind: SlackAutocompleteKind.emoji,
          nodeId: node.id,
          startOffset: emojiMatch.start,
          endOffset: pos.offset,
          query: q,
        ),
        items,
      );
      return;
    }

    _dismissAutocomplete();
  }

  void _showAutocomplete(
    SlackAutocompleteTrigger trigger,
    List<SlackAutocompleteItem> items,
  ) {
    if (items.isEmpty) {
      _dismissAutocomplete();
      return;
    }
    setState(() {
      _activeTrigger = trigger;
      _autocompleteItems = items;
      _autocompleteIndex = _autocompleteIndex.clamp(0, items.length - 1);
    });
    if (!_autocompletePortal.isShowing) {
      _autocompletePortal.show();
    }
  }

  void _dismissAutocomplete() {
    if (_activeTrigger == null && !_autocompletePortal.isShowing) {
      return;
    }
    if (_autocompletePortal.isShowing) {
      _autocompletePortal.hide();
    }
    if (mounted) {
      setState(() {
        _activeTrigger = null;
        _autocompleteItems = const [];
        _autocompleteIndex = 0;
      });
    }
  }

  bool _handleAutocompleteKeyEvent(KeyDownEvent event) {
    if (_activeTrigger == null || _autocompleteItems.isEmpty) {
      return false;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _autocompleteIndex = (_autocompleteIndex + 1) % _autocompleteItems.length;
      });
      return true;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _autocompleteIndex =
            (_autocompleteIndex - 1 + _autocompleteItems.length) % _autocompleteItems.length;
      });
      return true;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.tab) {
      _commitAutocompleteItem(_autocompleteItems[_autocompleteIndex]);
      return true;
    }
    if (key == LogicalKeyboardKey.escape) {
      _dismissAutocomplete();
      return true;
    }
    return false;
  }

  void _commitAutocompleteItem(SlackAutocompleteItem item) {
    final trigger = _activeTrigger;
    if (trigger == null) {
      return;
    }
    _dismissAutocomplete();

    if (item.user != null) {
      final user = item.user!;
      final label = "@${user.displayName}";
      SlackEditorCommands.replaceTriggerRange(
        editor: _editor,
        nodeId: trigger.nodeId,
        startOffset: trigger.startOffset,
        endOffset: trigger.endOffset,
        insertionText: label,
        attributions: {
          SlackMentionAttribution(
            targetId: user.id,
            label: label,
            isSelf: user.id == widget.controller.currentUserId,
          ),
        },
      );
      return;
    }

    if (item.broadcastHandle != null) {
      final label = "@${item.broadcastHandle}";
      SlackEditorCommands.replaceTriggerRange(
        editor: _editor,
        nodeId: trigger.nodeId,
        startOffset: trigger.startOffset,
        endOffset: trigger.endOffset,
        insertionText: label,
        attributions: {
          SlackMentionAttribution(
            targetId: item.broadcastHandle!,
            label: label,
            isBroadcast: true,
          ),
        },
      );
      return;
    }

    if (item.channel != null) {
      final ch = item.channel!;
      SlackEditorCommands.replaceTriggerRange(
        editor: _editor,
        nodeId: trigger.nodeId,
        startOffset: trigger.startOffset,
        endOffset: trigger.endOffset,
        insertionText: "#${ch.name}",
        attributions: {
          SlackChannelAttribution(channelId: ch.id, channelName: ch.name),
        },
      );
      return;
    }

    if (item.emoji != null) {
      SlackEditorCommands.replaceTriggerRange(
        editor: _editor,
        nodeId: trigger.nodeId,
        startOffset: trigger.startOffset,
        endOffset: trigger.endOffset,
        insertionText: item.emoji!.emoji,
      );
      return;
    }

    if (item.slashCommand == null) {
      return;
    }
    final cmd = item.slashCommand!;
    if (cmd.name == "/table") {
      _clearComposer();
      unawaited(_openInsertTableDialog());
      return;
    }
    SlackEditorCommands.replaceTriggerRange(
      editor: _editor,
      nodeId: trigger.nodeId,
      startOffset: trigger.startOffset,
      endOffset: trigger.endOffset,
      insertionText: cmd.name,
      appendSpace: cmd.hint.isNotEmpty,
    );
  }

  // --- Dialog & Action Triggers ---

  Future<void> _openAddLinkDialog() async {
    final selected = SlackEditorCommands.selectedPlainText(_document, _composer);
    final result = await showSlackAddLinkDialog(context, initialText: selected);
    if (result == null || !mounted) {
      return;
    }
    SlackEditorCommands.applyLink(
      _editor,
      _document,
      _composer,
      url: result.url,
      text: result.text.isEmpty ? null : result.text,
    );
    _editorFocusNode.requestFocus();
  }

  Future<void> _openCodeSnippetDialog() async {
    final initial = slackDocumentToPlainText(_document);
    final snippet = await showSlackCodeSnippetDialog(context, initialCode: initial);
    if (snippet == null || !mounted) {
      return;
    }
    setState(() {
      _attachments = _attachments.copyWith(snippets: [..._attachments.snippets, snippet]);
    });
    _recomputeState();
    _editorFocusNode.requestFocus();
  }

  Future<void> _openInsertTableDialog() async {
    final table = await showSlackInsertTableDialog(context);
    if (table == null || !mounted) {
      return;
    }
    _attachTable(table);
    _editorFocusNode.requestFocus();
  }

  void _insertTriggerChar(String ch) {
    _ensureCaretSelection();
    _editor.execute([InsertPlainTextAtCaretRequest(ch)]);
    _editorFocusNode.requestFocus();
  }

  void _insertEmojiFromPicker(SlackEmojiItem item) {
    _emojiPortal.hide();
    _ensureCaretSelection();
    _editor.execute([InsertPlainTextAtCaretRequest(item.emoji)]);
    _editorFocusNode.requestFocus();
  }

  void _ensureCaretSelection() {
    if (_composer.selection != null) {
      return;
    }
    final last = _document.last;
    final offset = last is TextNode ? last.text.length : 0;
    _composer.setSelectionWithReason(
      DocumentSelection.collapsed(
        position: DocumentPosition(
          nodeId: last.id,
          nodePosition: TextNodePosition(offset: offset),
        ),
      ),
      SelectionReason.userInteraction,
    );
  }

  void _applyMarkdownInPlace() {
    SlackEditorCommands.applyMarkdownFormattingInPlace(
      editor: _editor,
      document: _document,
      composer: _composer,
      usersByHandle: widget.controller.usersByHandle,
      channelsByName: widget.controller.channelsByName,
      currentUserId: widget.controller.currentUserId,
    );
  }

  void _attachSampleFile({required bool isImage}) {
    final nextFile = isImage
        ? SlackFileAttachment(
            id: "img_${DateTime.now().millisecondsSinceEpoch}",
            title: "dashboard_v4_preview.png",
            subtitle: "PNG Image • 312 kB",
            kind: SlackFileKind.image,
            badgeColor: const Color(0xFF1264A3),
            imageAccentColor: const Color(0xFF4A154B),
            imageCaption: "Q4 Desktop Shell Preview",
          )
        : SlackFileAttachment(
            id: "file_${DateTime.now().millisecondsSinceEpoch}",
            title: "Release_Checklist_4.53.pdf",
            subtitle: "PDF Document • 420 kB",
            kind: SlackFileKind.pdf,
            badgeColor: const Color(0xFFE01E5A),
          );
    setState(() {
      _attachments = _attachments.copyWith(files: [..._attachments.files, nextFile]);
    });
    _recomputeState();
  }

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final isMarkup = widget.controller.isMarkupMode;
    final showToolbar = _showFormattingToolbar && !isMarkup;
    final isInlineEdit = widget.mode == SlackComposerMode.inlineEdit;

    final keyboardActions = buildSlackKeyboardActions(
      onSendMessage: _submitMessage,
      onOpenLinkModal: () => unawaited(_openAddLinkDialog()),
      onConvertToCodeSnippet: () => unawaited(_openCodeSnippetDialog()),
      onApplyMarkdownFormatting: _applyMarkdownInPlace,
      onAutocompleteKeyEvent: _handleAutocompleteKeyEvent,
      onPastedTable: _attachTable,
      onEditLastMessage: widget.mode == SlackComposerMode.channel
          ? () => widget.controller.startEditingLastOwnMessage()
          : null,
      onCancelInlineEdit: isInlineEdit ? widget.onCancelInlineEdit : null,
      onOpenQuickSwitcher: widget.onOpenQuickSwitcher,
      onOpenShortcutsModal: widget.onOpenShortcutsModal,
      onFocusChannelSearch: widget.onFocusChannelSearch,
    );

    return OverlayPortal(
      controller: _autocompletePortal,
      overlayChildBuilder: (overlayContext) {
        final trigger = _activeTrigger;
        if (trigger == null || _autocompleteItems.isEmpty) {
          return const SizedBox.shrink();
        }
        return Positioned(
          left: 0,
          top: 0,
          child: CompositedTransformFollower(
            link: _composerLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.topLeft,
            followerAnchor: Alignment.bottomLeft,
            offset: const Offset(0, -6),
            child: SlackTheme(
              palette: palette,
              child: SlackAutocompletePopover(
                kind: trigger.kind,
                query: trigger.query,
                items: _autocompleteItems,
                selectedIndex: _autocompleteIndex,
                onSelect: _commitAutocompleteItem,
                onHoverIndex: (idx) {
                  if (_autocompleteIndex != idx) {
                    setState(() => _autocompleteIndex = idx);
                  }
                },
              ),
            ),
          ),
        );
      },
      child: CompositedTransformTarget(
        link: _composerLink,
        child: Container(
          decoration: BoxDecoration(
            color: palette.composerBg,
            borderRadius: BorderRadius.circular(SlackLayout.composerOuterRadius),
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SlackLayout.composerOuterRadius),
            border: Border.all(
              color: _isFocused ? palette.composerFocusedBorder : palette.composerBorder,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(SlackLayout.composerOuterRadius),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              // 1. Top WYSIWYG Formatting Toolbar (`S03`, `S05`)
              if (showToolbar) _buildFormattingToolbar(palette),

              // 2. SuperEditor Rich Text Input Area + Top-Right `↕` Expand Toggle (`S03`)
              Stack(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: _isExpandedHeight ? 150 : 42,
                      maxHeight: _isExpandedHeight ? 300 : 180,
                    ),
                    child: CustomScrollView(
                      controller: _editorScrollController,
                      shrinkWrap: true,
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 36, 6),
                          sliver: SuperEditor(
                            editor: _editor,
                            focusNode: _editorFocusNode,
                            documentLayoutKey: _docLayoutKey,
                            inputRole: "slack_composer_${widget.mode.name}_${identityHashCode(this)}",
                            gestureMode: DocumentGestureMode.mouse,
                            selectionPolicies: const SuperEditorSelectionPolicies(
                              clearSelectionWhenEditorLosesFocus: false,
                              clearSelectionWhenImeConnectionCloses: false,
                            ),
                            stylesheet: buildSlackEditorStylesheet(
                              palette,
                              isMarkupMode: isMarkup,
                            ),
                            selectionStyle: SelectionStyles(
                              selectionColor: palette.linkAndMentionBlue.withValues(alpha: 0.25),
                            ),
                            documentOverlayBuilders: [
                              if (_isFocused)
                                DefaultCaretOverlayBuilder(
                                  caretStyle: CaretStyle(
                                    color: palette.primaryInk,
                                  ),
                                ),
                            ],
                            documentUnderlayBuilders: [
                              SlackComposerInlinePillUnderlayBuilder(
                                palette: palette,
                                isMarkupMode: isMarkup,
                              ),
                            ],
                            componentBuilders: [
                              SlackComposerComponentBuilder(
                                palette: palette,
                                placeholderText: widget.placeholderText,
                                isMarkupMode: isMarkup,
                              ),
                              ...defaultComponentBuilders,
                            ],
                            keyboardActions: [
                              ...keyboardActions,
                              ...defaultKeyboardActions,
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isInlineEdit)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Tooltip(
                        message: _isExpandedHeight ? "Collapse writing area" : "Expand writing area",
                        child: InkWell(
                          onTap: () => setState(() => _isExpandedHeight = !_isExpandedHeight),
                          borderRadius: BorderRadius.circular(4),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.unfold_more_rounded,
                              size: 17,
                              color: palette.secondaryMutedInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              // 3. Staged Attachments Strip (Native Table chip `S13`, Snippets, Files)
              if (_attachments.isNotEmpty) _buildStagedAttachments(palette),

              // 4. Bottom Action Bar (`S03`, `S04`, `S05`) or Inline Edit Save/Cancel Bar
              if (isInlineEdit)
                _buildInlineEditBottomBar(palette)
              else
                _buildBottomActionBar(palette, isMarkup: isMarkup),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormattingToolbar(SlackPalette palette) {
    final f = _activeFormats;
    return Container(
      height: SlackLayout.composerToolbarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: palette.composerToolbarBg,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SlackLayout.composerOuterRadius - 1),
        ),
        border: Border(bottom: BorderSide(color: palette.panelDivider.withValues(alpha: 0.6))),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Group 1: B, I, U, S, ¶ ⌄
            _ToolbarButton(
              tooltip: "Bold (⌘B)",
              isActive: f.isBold,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.toggleInlineAttribution(_editor, _composer, boldAttribution);
                _editorFocusNode.requestFocus();
              },
              child: SlackIcons.bold(color: _iconColor(palette, f.isBold)),
            ),
            _ToolbarButton(
              tooltip: "Italic (⌘I)",
              isActive: f.isItalic,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.toggleInlineAttribution(_editor, _composer, italicsAttribution);
                _editorFocusNode.requestFocus();
              },
              child: SlackIcons.italic(color: _iconColor(palette, f.isItalic)),
            ),
            _ToolbarButton(
              tooltip: "Underline (⌘U)",
              isActive: f.isUnderline,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.toggleInlineAttribution(
                  _editor,
                  _composer,
                  underlineAttribution,
                );
                _editorFocusNode.requestFocus();
              },
              child: SlackIcons.underline(color: _iconColor(palette, f.isUnderline)),
            ),
            _ToolbarButton(
              tooltip: "Strikethrough (⌘⇧X)",
              isActive: f.isStrikethrough,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.toggleInlineAttribution(
                  _editor,
                  _composer,
                  strikethroughAttribution,
                );
                _editorFocusNode.requestFocus();
              },
              child: SlackIcons.strikethrough(color: _iconColor(palette, f.isStrikethrough)),
            ),
            PopupMenuButton<SlackHeadingLevel>(
              tooltip: "Heading & text style",
              color: palette.popoverBg,
              surfaceTintColor: Colors.transparent,
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
                side: BorderSide(color: palette.popoverBorder),
              ),
              offset: const Offset(0, 34),
              onSelected: (level) {
                _ensureCaretSelection();
                SlackEditorCommands.setHeadingLevel(_editor, _document, _composer, level);
                _editorFocusNode.requestFocus();
              },
              itemBuilder: (context) => [
                _headingMenuItem(
                  SlackHeadingLevel.normal,
                  "Normal text",
                  14.5,
                  FontWeight.w400,
                  f.headingLevel == SlackHeadingLevel.normal,
                  palette,
                ),
                _headingMenuItem(
                  SlackHeadingLevel.big,
                  "Big heading",
                  19,
                  FontWeight.w900,
                  f.headingLevel == SlackHeadingLevel.big,
                  palette,
                ),
                _headingMenuItem(
                  SlackHeadingLevel.medium,
                  "Medium heading",
                  16.5,
                  FontWeight.w900,
                  f.headingLevel == SlackHeadingLevel.medium,
                  palette,
                ),
                _headingMenuItem(
                  SlackHeadingLevel.small,
                  "Small heading",
                  14.5,
                  FontWeight.w900,
                  f.headingLevel == SlackHeadingLevel.small,
                  palette,
                ),
              ],
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: f.headingLevel != SlackHeadingLevel.normal
                      ? palette.composerActiveFormatPill
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: Alignment.center,
                child: SlackIcons.headingPilcrow(
                  color: _iconColor(palette, f.headingLevel != SlackHeadingLevel.normal),
                ),
              ),
            ),

            _ToolbarDivider(palette: palette),

            // Group 2: Link, Ordered list, Bulleted list
            _ToolbarButton(
              tooltip: "Link (⌘⇧U)",
              isActive: f.hasLink,
              palette: palette,
              onPressed: () => unawaited(_openAddLinkDialog()),
              child: Icon(
                Icons.link_rounded,
                size: 17,
                color: _iconColor(palette, f.hasLink),
              ),
            ),
            _ToolbarButton(
              tooltip: "Ordered list (⌘⇧7)",
              isActive: f.isOrderedList,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.toggleList(
                  _editor,
                  _document,
                  _composer,
                  type: ListItemType.ordered,
                );
                _editorFocusNode.requestFocus();
              },
              child: Icon(
                Icons.format_list_numbered_rounded,
                size: 17,
                color: _iconColor(palette, f.isOrderedList),
              ),
            ),
            _ToolbarButton(
              tooltip: "Bulleted list (⌘⇧8)",
              isActive: f.isBulletList,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.toggleList(
                  _editor,
                  _document,
                  _composer,
                  type: ListItemType.unordered,
                );
                _editorFocusNode.requestFocus();
              },
              child: Icon(
                Icons.format_list_bulleted_rounded,
                size: 17,
                color: _iconColor(palette, f.isBulletList),
              ),
            ),

            _ToolbarDivider(palette: palette),

            // Group 3: Blockquote, Inline code, Code block, Horizontal divider
            _ToolbarButton(
              tooltip: "Blockquote (⌘⇧9)",
              isActive: f.isBlockquote,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.toggleBlockquote(_editor, _document, _composer);
                _editorFocusNode.requestFocus();
              },
              child: SlackIcons.blockquote(color: _iconColor(palette, f.isBlockquote)),
            ),
            _ToolbarButton(
              tooltip: "Code (⌘⇧C)",
              isActive: f.isInlineCode,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.toggleInlineAttribution(_editor, _composer, codeAttribution);
                _editorFocusNode.requestFocus();
              },
              child: Icon(
                Icons.code_rounded,
                size: 17,
                color: _iconColor(palette, f.isInlineCode),
              ),
            ),
            _ToolbarButton(
              tooltip: "Code block (⌘⌥⇧C)",
              isActive: f.isCodeBlock,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.toggleCodeBlock(_editor, _document, _composer);
                _editorFocusNode.requestFocus();
              },
              child: SlackIcons.codeBlock(color: _iconColor(palette, f.isCodeBlock)),
            ),
            _ToolbarButton(
              tooltip: "Divider",
              isActive: false,
              palette: palette,
              onPressed: () {
                _ensureCaretSelection();
                SlackEditorCommands.insertHorizontalDivider(_editor, _document, _composer);
                _editorFocusNode.requestFocus();
              },
              child: SlackIcons.divider(color: palette.secondaryMutedInk),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<SlackHeadingLevel> _headingMenuItem(
    SlackHeadingLevel level,
    String label,
    double size,
    FontWeight weight,
    bool selected,
    SlackPalette palette,
  ) {
    return PopupMenuItem<SlackHeadingLevel>(
      value: level,
      height: 36,
      child: Row(
        children: [
          SizedBox(
            width: 18,
            child: selected
                ? Icon(Icons.check_rounded, size: 15, color: palette.linkAndMentionBlue)
                : null,
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: SlackTypography.primaryFontFamily,
              fontSize: size,
              fontWeight: weight,
              color: palette.primaryInk,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStagedAttachments(SlackPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          // Native Slack Table preview chips (`S13`)
          for (var i = 0; i < _attachments.tables.length; i++)
            _StagedTableChip(
              table: _attachments.tables[i],
              palette: palette,
              onRemove: () {
                final next = List<SlackTableData>.from(_attachments.tables)..removeAt(i);
                setState(() => _attachments = _attachments.copyWith(tables: next));
                _recomputeState();
              },
            ),
          // Staged code snippets
          for (var i = 0; i < _attachments.snippets.length; i++)
            _StagedGenericChip(
              icon: Icons.code_rounded,
              title: _attachments.snippets[i].title,
              subtitle: _attachments.snippets[i].language,
              palette: palette,
              onRemove: () {
                final next = List<SlackCodeSnippet>.from(_attachments.snippets)..removeAt(i);
                setState(() => _attachments = _attachments.copyWith(snippets: next));
                _recomputeState();
              },
            ),
          // Staged files / images
          for (var i = 0; i < _attachments.files.length; i++)
            _StagedGenericChip(
              icon: _attachments.files[i].kind == SlackFileKind.image
                  ? Icons.image_outlined
                  : Icons.description_outlined,
              title: _attachments.files[i].title,
              subtitle: _attachments.files[i].subtitle,
              palette: palette,
              onRemove: () {
                final next = List<SlackFileAttachment>.from(_attachments.files)..removeAt(i);
                setState(() => _attachments = _attachments.copyWith(files: next));
                _recomputeState();
              },
            ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar(SlackPalette palette, {required bool isMarkup}) {
    return Container(
      height: SlackLayout.composerBottomBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          // `+` Attach / Create menu (`S03`, `S05`)
          PopupMenuButton<String>(
            tooltip: "Attach & create",
            color: palette.popoverBg,
            surfaceTintColor: Colors.transparent,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
              side: BorderSide(color: palette.popoverBorder),
            ),
            offset: const Offset(0, -180),
            onSelected: (value) {
              switch (value) {
                case "image":
                  _attachSampleFile(isImage: true);
                case "file":
                  _attachSampleFile(isImage: false);
                case "snippet":
                  unawaited(_openCodeSnippetDialog());
                case "table":
                  unawaited(_openInsertTableDialog());
              }
            },
            itemBuilder: (context) => [
              _attachMenuItem("image", Icons.image_outlined, "Upload image", palette),
              _attachMenuItem("file", Icons.attach_file_rounded, "Upload file from computer", palette),
              _attachMenuItem("snippet", Icons.code_rounded, "Create a code snippet (⌘⇧Enter)", palette),
              _attachMenuItem("table", Icons.table_chart_outlined, "Insert table", palette),
            ],
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: palette.composerPlusButtonBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(Icons.add_rounded, size: 18, color: palette.primaryInk),
            ),
          ),

          const SizedBox(width: 4),

          // `Aa` Formatting toolbar toggle (hidden in Markup mode per `S04`)
          if (!isMarkup)
            _ToolbarButton(
              tooltip: _showFormattingToolbar ? "Hide formatting" : "Show formatting",
              isActive: false,
              palette: palette,
              onPressed: () =>
                  setState(() => _showFormattingToolbar = !_showFormattingToolbar),
              child: SlackIcons.formatToggleAa(
                color: palette.secondaryMutedInk,
                isActive: _showFormattingToolbar,
              ),
            ),

          // `☺` Emoji Picker popover (`S03`, `S05`, `S11`)
          OverlayPortal(
            controller: _emojiPortal,
            overlayChildBuilder: (overlayContext) {
              return Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: _emojiPortal.hide,
                    ),
                  ),
                  CompositedTransformFollower(
                    link: _emojiLink,
                    showWhenUnlinked: false,
                    targetAnchor: Alignment.topLeft,
                    followerAnchor: Alignment.bottomLeft,
                    offset: const Offset(-10, -8),
                    child: SlackTheme(
                      palette: palette,
                      child: SlackEmojiPicker(onSelect: _insertEmojiFromPicker),
                    ),
                  ),
                ],
              );
            },
            child: CompositedTransformTarget(
              link: _emojiLink,
              child: _ToolbarButton(
                tooltip: "Emoji",
                isActive: false,
                palette: palette,
                onPressed: _emojiPortal.toggle,
                child: Icon(
                  Icons.sentiment_satisfied_outlined,
                  size: 18,
                  color: palette.secondaryMutedInk,
                ),
              ),
            ),
          ),

          // `@` Mention trigger (`S04`, `S05`)
          _ToolbarButton(
            tooltip: "Mention someone",
            isActive: false,
            palette: palette,
            onPressed: () => _insertTriggerChar("@"),
            child: Icon(Icons.alternate_email_rounded, size: 17, color: palette.secondaryMutedInk),
          ),

          // `✎` Dec 2026 Drafts button (`S03`, `S05`)
          if (widget.mode == SlackComposerMode.channel)
            _ToolbarButton(
              tooltip: "Drafts & sent",
              isActive: false,
              palette: palette,
              onPressed: () => widget.controller.selectHomeSubView(SlackHomeSubView.draftsAndSent),
              child: Icon(Icons.edit_outlined, size: 17, color: palette.secondaryMutedInk),
            ),

          // `[/]` Slash commands trigger (`S04`, `S05`)
          _ToolbarButton(
            tooltip: "Run shortcut / slash command",
            isActive: false,
            palette: palette,
            onPressed: () => _insertTriggerChar("/"),
            child: SlackIcons.slashShortcut(color: palette.secondaryMutedInk),
          ),

          if (isMarkup) ...[
            const SizedBox(width: 8),
            Text(
              "Markup mode",
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 11.5,
                color: palette.tertiaryMutedInk,
              ),
            ),
          ],

          const Spacer(),

          // Send + Schedule split button (`S01`, `S02`, `S05`)
          _buildSendControl(palette),
        ],
      ),
    );
  }

  Widget _buildSendControl(SlackPalette palette) {
    final enabled = _hasContent;
    final bg = enabled ? palette.sendButtonActiveBg : palette.sendButtonDisabledBg;
    final fg = enabled ? Colors.white : palette.sendIconDisabledInk;

    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SlackLayout.sendButtonRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: "Send now (Enter)",
            child: InkWell(
              onTap: enabled ? _submitMessage : null,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(SlackLayout.sendButtonRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                child: Icon(Icons.send_rounded, size: 15, color: fg),
              ),
            ),
          ),
          if (widget.onSchedule != null) ...[
            ColoredBox(
              color: enabled
                  ? Colors.white.withValues(alpha: 0.28)
                  : palette.panelDivider,
              child: const SizedBox(width: 1, height: 16),
            ),
            PopupMenuButton<String>(
              enabled: enabled,
              tooltip: "Schedule for later",
              color: palette.popoverBg,
              offset: const Offset(-160, -180),
              onSelected: (choice) {
                final now = DateTime.now();
                final (scheduledTime, label) = switch (choice) {
                  "later" => (now.add(const Duration(hours: 2)), "Later today"),
                  "tomorrow" => (
                      DateTime(now.year, now.month, now.day + 1, 9),
                      "Tomorrow at 9:00 AM",
                    ),
                  _ => (
                      DateTime(now.year, now.month, now.day + 3, 9),
                      "Monday at 9:00 AM",
                    ),
                };
                final snapDoc = cloneSlackDocument(_document);
                final snapAtt = _attachments;
                _clearComposer();
                widget.onSchedule!(snapDoc, snapAtt, scheduledTime, label);
              },
              itemBuilder: (context) => [
                PopupMenuItem<String>(
                  enabled: false,
                  height: 30,
                  child: Text(
                    "Schedule message",
                    style: TextStyle(
                      fontFamily: SlackTypography.primaryFontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: palette.secondaryMutedInk,
                    ),
                  ),
                ),
                _scheduleMenuItem("later", "Later today", palette),
                _scheduleMenuItem("tomorrow", "Tomorrow at 9:00 AM", palette),
                _scheduleMenuItem("monday", "Monday at 9:00 AM", palette),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                child: Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: fg),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInlineEditBottomBar(SlackPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
      child: Row(
        children: [
          _ToolbarButton(
            tooltip: "Toggle formatting",
            isActive: false,
            palette: palette,
            onPressed: () =>
                setState(() => _showFormattingToolbar = !_showFormattingToolbar),
            child: SlackIcons.formatToggleAa(
              color: palette.secondaryMutedInk,
              isActive: _showFormattingToolbar,
            ),
          ),
          const Spacer(),
          OutlinedButton(
            onPressed: widget.onCancelInlineEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.primaryInk,
              side: BorderSide(color: palette.composerBorder),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 30),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            ),
            child: const Text("Cancel", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _hasContent ? _submitMessage : null,
            style: FilledButton.styleFrom(
              backgroundColor: palette.sendButtonActiveBg,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              minimumSize: const Size(0, 30),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
            ),
            child: const Text(
              "Save Changes",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _attachMenuItem(
    String value,
    IconData icon,
    String label,
    SlackPalette palette,
  ) {
    return PopupMenuItem<String>(
      value: value,
      height: 36,
      child: Row(
        children: [
          Icon(icon, size: 17, color: palette.secondaryMutedInk),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontFamily: SlackTypography.primaryFontFamily,
              fontFamilyFallback: SlackTypography.fontFamilyFallback,
              fontSize: 13.5,
              color: palette.primaryInk,
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _scheduleMenuItem(String value, String label, SlackPalette palette) {
    return PopupMenuItem<String>(
      value: value,
      height: 34,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: SlackTypography.primaryFontFamily,
          fontSize: 13.5,
          color: palette.primaryInk,
        ),
      ),
    );
  }

  Color _iconColor(SlackPalette palette, bool active) {
    return active ? palette.primaryInk : palette.secondaryMutedInk;
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.tooltip,
    required this.isActive,
    required this.palette,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final bool isActive;
  final SlackPalette palette;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          width: 28,
          height: 28,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: isActive ? palette.composerActiveFormatPill : Colors.transparent,
            borderRadius: BorderRadius.circular(5),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider({required this.palette});

  final SlackPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: ColoredBox(
        color: palette.panelDivider,
        child: const SizedBox(width: 1, height: 18),
      ),
    );
  }
}

/// Native Slack Table staging chip inside composer (`S13`).
class _StagedTableChip extends StatelessWidget {
  const _StagedTableChip({
    required this.table,
    required this.palette,
    required this.onRemove,
  });

  final SlackTableData table;
  final SlackPalette palette;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: palette.composerBg,
        borderRadius: BorderRadius.circular(SlackLayout.tableOuterRadius),
        border: Border.all(color: palette.composerBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Table",
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: palette.headerTitleInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text.rich(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  TextSpan(
                    style: TextStyle(
                      fontFamily: SlackTypography.primaryFontFamily,
                      fontSize: 12.5,
                      color: palette.secondaryMutedInk,
                    ),
                    children: [
                      TextSpan(
                        text: table.headerSummary,
                        style: TextStyle(fontWeight: FontWeight.w700, color: palette.primaryInk),
                      ),
                      if (table.firstRowSummary.isNotEmpty) ...[
                        const TextSpan(text: "  |  "),
                        TextSpan(text: table.firstRowSummary),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(Icons.close_rounded, size: 15, color: palette.secondaryMutedInk),
            ),
          ),
        ],
      ),
    );
  }
}

class _StagedGenericChip extends StatelessWidget {
  const _StagedGenericChip({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.palette,
    required this.onRemove,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final SlackPalette palette;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
      decoration: BoxDecoration(
        color: palette.composerBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.composerBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: palette.linkAndMentionBlue),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: palette.primaryInk,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 11,
                  color: palette.secondaryMutedInk,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(12),
            child: Icon(Icons.close_rounded, size: 15, color: palette.secondaryMutedInk),
          ),
        ],
      ),
    );
  }
}
