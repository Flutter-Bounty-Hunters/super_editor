import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/infrastructure/editor/antigravity_document_components.dart";
import "package:antigravity/infrastructure/editor/antigravity_stylesheet.dart";
import "package:antigravity/infrastructure/overlays/antigravity_autocomplete_popover.dart";
import "package:antigravity/infrastructure/overlays/antigravity_composer_pickers.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

enum _ComposerPopoverKind {
  none,
  mention,
  slash,
  model,
  permissions,
  addContext,
  pendingComments,
}

/// Docked `SuperEditor`-powered Prompt Composer matching `S01`, `S05`, `S06`, `S07`, `S08`, `S11`.
class AntigravityPromptComposer extends StatefulWidget {
  const AntigravityPromptComposer({
    super.key,
    required this.controller,
    this.compact = false,
  });

  final AntigravityWorkspaceController controller;
  final bool compact;

  @override
  State<AntigravityPromptComposer> createState() => _AntigravityPromptComposerState();
}

class _AntigravityPromptComposerState extends State<AntigravityPromptComposer> {
  static String _truncate(String input, int maxChars) {
    final singleLine = input.replaceAll(RegExp(r"\s+"), " ").trim();
    if (singleLine.length <= maxChars) {
      return singleLine;
    }
    return "${singleLine.substring(0, maxChars)}…";
  }

  late MutableDocument _document;
  late MutableDocumentComposer _composer;
  late Editor _editor;
  final _focusNode = FocusNode();
  final _composerScrollController = ScrollController();

  _ComposerPopoverKind _activePopover = _ComposerPopoverKind.none;
  var _triggerQuery = "";
  var _triggerStartOffset = -1;
  String? _triggerNodeId;
  var _autocompleteIndex = 0;
  var _tokenCounter = 0;
  var _lastFocusRequestCount = 0;

  @override
  void initState() {
    super.initState();
    _lastFocusRequestCount = widget.controller.composerFocusRequestCount;
    widget.controller.addListener(_onControllerChanged);
    _initEditor();
  }

  @override
  void didUpdateWidget(covariant AntigravityPromptComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      _lastFocusRequestCount = widget.controller.composerFocusRequestCount;
      widget.controller.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged() {
    if (!mounted) {
      return;
    }
    final count = widget.controller.composerFocusRequestCount;
    if (count > _lastFocusRequestCount) {
      _lastFocusRequestCount = count;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusComposerAtEnd();
        }
      });
    }
  }

  void _focusComposerAtEnd() {
    _focusNode.requestFocus();
    if (_composer.selection == null && _document.nodeCount > 0) {
      final lastNode = _document.getNodeAt(_document.nodeCount - 1);
      if (lastNode is TextNode) {
        _editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: lastNode.id,
                nodePosition: TextNodePosition(offset: lastNode.text.length),
              ),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
      }
    }
  }

  void _initEditor() {
    _document = MutableDocument(
      nodes: [
        ParagraphNode(id: "composer_0", text: AttributedText()),
      ],
    );
    _composer = MutableDocumentComposer();
    _editor = createDefaultDocumentEditor(document: _document, composer: _composer);
    _document.addListener(_onDocumentOrSelectionChanged);
    _composer.selectionNotifier.addListener(_onDocumentOrSelectionChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _document.removeListener(_onDocumentOrSelectionChanged);
    _composer.selectionNotifier.removeListener(_onDocumentOrSelectionChanged);
    _composer.dispose();
    _focusNode.dispose();
    _composerScrollController.dispose();
    super.dispose();
  }

  String _plainPromptText() {
    final buf = StringBuffer();
    for (var i = 0; i < _document.nodeCount; i++) {
      final node = _document.getNodeAt(i);
      if (node is TextNode) {
        if (i > 0) {
          buf.write("\n");
        }
        buf.write(node.text.toPlainText(includePlaceholders: false));
      }
    }
    return buf.toString();
  }

  bool get _hasInlineTokens {
    for (var i = 0; i < _document.nodeCount; i++) {
      final node = _document.getNodeAt(i);
      if (node is TextNode && node.text.placeholders.isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  bool get _hasSendableContent {
    return _plainPromptText().trim().isNotEmpty ||
        _hasInlineTokens ||
        widget.controller.pendingComments.isNotEmpty ||
        widget.controller.pendingQuotes.isNotEmpty ||
        widget.controller.pendingAttachments.isNotEmpty;
  }

  void _onDocumentOrSelectionChanged([Object? _]) {
    if (!mounted) {
      return;
    }
    _detectInlineTrigger();
    setState(() {});
  }

  bool _isOnlyLeadingSlashCommands(TextNode node, int upToOffset) {
    if (_document.getNodeIndexById(node.id) != 0) {
      return false;
    }
    final plain = node.text.toPlainText();
    for (var i = 0; i < upToOffset; i++) {
      final ch = plain[i];
      if (ch == " " || ch == "\t") {
        continue;
      }
      if (ch == AttributedText.placeholderCharacter &&
          node.text.placeholders[i] is SlashCommandTokenPlaceholder) {
        continue;
      }
      return false;
    }
    return true;
  }

  void _detectInlineTrigger() {
    final selection = _composer.selection;
    if (selection == null || !selection.isCollapsed) {
      if (_activePopover == _ComposerPopoverKind.mention || _activePopover == _ComposerPopoverKind.slash) {
        _activePopover = _ComposerPopoverKind.none;
      }
      return;
    }

    final node = _document.getNodeById(selection.extent.nodeId);
    final pos = selection.extent.nodePosition;
    if (node is! TextNode || pos is! TextNodePosition) {
      return;
    }

    final plain = node.text.toPlainText();
    final offset = pos.offset.clamp(0, plain.length);
    final beforeCaret = plain.substring(0, offset);

    // Scoped `@conversation:` or `@rules:` allows spaces inside the search query (e.g., `@conversation:rate limiter`).
    final scopedAtMatch =
        RegExp("(?:^|\\s|\\uFFFC)@((?:rules|conversation):[^@\\uFFFC]*)\$", caseSensitive: false)
            .firstMatch(beforeCaret);
    if (scopedAtMatch != null) {
      final full = scopedAtMatch.group(0)!;
      final atIndex = beforeCaret.length - full.length + (full.startsWith("@") ? 0 : 1);
      final nextQuery = scopedAtMatch.group(1) ?? "";
      if (_activePopover != _ComposerPopoverKind.mention || _triggerQuery != nextQuery) {
        _autocompleteIndex = 0;
      }
      _triggerNodeId = node.id;
      _triggerStartOffset = atIndex;
      _triggerQuery = nextQuery;
      _activePopover = _ComposerPopoverKind.mention;
      return;
    }

    // General `@` mention trigger preceded by start-of-line, whitespace, or an inline token placeholder.
    final atMatch = RegExp("(?:^|\\s|\\uFFFC)@([^\\s@\\uFFFC]*)\$").firstMatch(beforeCaret);
    if (atMatch != null) {
      final full = atMatch.group(0)!;
      final atIndex = beforeCaret.length - full.length + (full.startsWith("@") ? 0 : 1);
      final nextQuery = atMatch.group(1) ?? "";
      if (_activePopover != _ComposerPopoverKind.mention || _triggerQuery != nextQuery) {
        _autocompleteIndex = 0;
      }
      _triggerNodeId = node.id;
      _triggerStartOffset = atIndex;
      _triggerQuery = nextQuery;
      _activePopover = _ComposerPopoverKind.mention;
      return;
    }

    // `/` slash command trigger ONLY at start of prompt or immediately after leading slash-command tokens.
    final slashMatch = RegExp("(?:^|\\s|\\uFFFC)/([^\\s/\\uFFFC]*)\$").firstMatch(beforeCaret);
    if (slashMatch != null) {
      final full = slashMatch.group(0)!;
      final slashIndex = beforeCaret.length - full.length + (full.startsWith("/") ? 0 : 1);
      if (_isOnlyLeadingSlashCommands(node, slashIndex)) {
        final nextQuery = slashMatch.group(1) ?? "";
        if (_activePopover != _ComposerPopoverKind.slash || _triggerQuery != nextQuery) {
          _autocompleteIndex = 0;
        }
        _triggerNodeId = node.id;
        _triggerStartOffset = slashIndex;
        _triggerQuery = nextQuery;
        _activePopover = _ComposerPopoverKind.slash;
        return;
      }
    }

    if (_activePopover == _ComposerPopoverKind.mention || _activePopover == _ComposerPopoverKind.slash) {
      _activePopover = _ComposerPopoverKind.none;
      _triggerQuery = "";
      _triggerStartOffset = -1;
      _triggerNodeId = null;
    }
  }

  void _deleteTriggerRange() {
    final nodeId = _triggerNodeId;
    final selection = _composer.selection;
    if (nodeId == null || _triggerStartOffset < 0 || selection == null) {
      return;
    }
    final pos = selection.extent.nodePosition;
    if (pos is! TextNodePosition || pos.offset <= _triggerStartOffset) {
      return;
    }
    final range = DocumentRange(
      start: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: _triggerStartOffset)),
      end: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: pos.offset)),
    );
    _editor.execute([
      DeleteContentRequest(documentRange: range),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: _triggerStartOffset)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  void _selectMention(MentionItem item) {
    // Selecting `Rules` or `Conversation` from bare `@` opens the scoped `@rules:` / `@conversation:` sub-menu.
    if (item.id == "rule_browse" || item.id == "conv_browse") {
      final prefix = item.id == "rule_browse" ? "@rules:" : "@conversation:";
      _deleteTriggerRange();
      _editor.execute([
        InsertPlainTextAtCaretRequest(prefix),
      ]);
      setState(() {
        _autocompleteIndex = 0;
      });
      _focusNode.requestFocus();
      return;
    }

    _deleteTriggerRange();
    final placeholder = MentionTokenPlaceholder(
      id: "${item.id}_${_tokenCounter++}",
      label: item.label,
      kind: item.kind,
      path: item.path,
    );
    _editor.execute([
      InsertInlinePlaceholderAtCaretRequest(placeholder),
      const InsertPlainTextAtCaretRequest(" "),
    ]);
    setState(() {
      _activePopover = _ComposerPopoverKind.none;
      _triggerQuery = "";
      _triggerStartOffset = -1;
      _triggerNodeId = null;
    });
    _focusNode.requestFocus();
  }

  void _selectSlashCommand(SlashCommandItem item) {
    _deleteTriggerRange();
    final placeholder = SlashCommandTokenPlaceholder(
      id: "cmd_${item.name}_${_tokenCounter++}",
      name: item.name,
    );
    _editor.execute([
      InsertInlinePlaceholderAtCaretRequest(placeholder),
      const InsertPlainTextAtCaretRequest(" "),
    ]);
    setState(() {
      _activePopover = _ComposerPopoverKind.none;
      _triggerQuery = "";
      _triggerStartOffset = -1;
      _triggerNodeId = null;
    });
    _focusNode.requestFocus();
  }

  void _insertCharacterAtCaret(String char) {
    final node = _document.getNodeAt(0);
    if (node is! TextNode) {
      return;
    }
    final targetPos = _composer.selection?.extent ??
        DocumentPosition(
          nodeId: node.id,
          nodePosition: TextNodePosition(offset: node.text.length),
        );
    _editor.execute([
      ChangeSelectionRequest(
        DocumentSelection.collapsed(position: targetPos),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
      InsertPlainTextAtCaretRequest(char),
    ]);
    _focusNode.requestFocus();
  }

  void _insertSlashTrigger() {
    final firstNode = _document.getNodeAt(0);
    if (firstNode is! TextNode) {
      return;
    }
    // Place `/` immediately after any leading slash-command tokens (+ space) so the `/` menu always opens cleanly.
    final plain = firstNode.text.toPlainText();
    var insertOffset = 0;
    while (insertOffset < plain.length) {
      final ch = plain[insertOffset];
      if (ch == " " ||
          (ch == AttributedText.placeholderCharacter &&
              firstNode.text.placeholders[insertOffset] is SlashCommandTokenPlaceholder)) {
        insertOffset++;
      } else {
        break;
      }
    }
    _editor.execute([
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: firstNode.id,
            nodePosition: TextNodePosition(offset: insertOffset),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
      const InsertPlainTextAtCaretRequest("/"),
    ]);
    _focusNode.requestFocus();
  }

  ({
    String plainText,
    List<PromptChip> commands,
    List<PromptChip> mentions,
    List<PromptInlineSegment> segments,
  }) _extractPromptPayload() {
    final textBuf = StringBuffer();
    final commands = <PromptChip>[];
    final mentions = <PromptChip>[];
    final segments = <PromptInlineSegment>[];

    for (var nodeIndex = 0; nodeIndex < _document.nodeCount; nodeIndex++) {
      final node = _document.getNodeAt(nodeIndex);
      if (node is! TextNode) {
        continue;
      }
      if (nodeIndex > 0) {
        textBuf.write("\n");
        segments.add(const PromptTextSegment("\n"));
      }
      final attributed = node.text;
      final plain = attributed.toPlainText();
      final currentRun = StringBuffer();

      void flushRun() {
        if (currentRun.isNotEmpty) {
          final chunk = currentRun.toString();
          segments.add(PromptTextSegment(chunk));
          textBuf.write(chunk);
          currentRun.clear();
        }
      }

      for (var i = 0; i < plain.length; i++) {
        final placeholder = attributed.placeholders[i];
        if (placeholder is AntigravityInlineTokenPlaceholder) {
          flushRun();
          final chip = placeholder.toPromptChip();
          segments.add(PromptChipSegment(chip));
          if (chip.isCommand) {
            commands.add(chip);
          } else {
            mentions.add(chip);
          }
        } else if (plain[i] != AttributedText.placeholderCharacter) {
          currentRun.write(plain[i]);
        }
      }
      flushRun();
    }

    return (
      plainText: textBuf.toString().trim(),
      commands: commands,
      mentions: mentions,
      segments: segments,
    );
  }

  void _submit() {
    if (!_hasSendableContent) {
      return;
    }
    final payload = _extractPromptPayload();

    // Reset document
    _document.removeListener(_onDocumentOrSelectionChanged);
    _composer.selectionNotifier.removeListener(_onDocumentOrSelectionChanged);
    _composer.dispose();

    _initEditor();
    setState(() {
      _activePopover = _ComposerPopoverKind.none;
      _triggerQuery = "";
      _triggerStartOffset = -1;
      _triggerNodeId = null;
    });

    widget.controller.submitPrompt(
      text: payload.plainText,
      commandChips: payload.commands,
      mentionChips: payload.mentions,
      inlineSegments: payload.segments,
    );
  }

  ExecutionInstruction _handleComposerKey({
    required SuperEditorContext editContext,
    required KeyEvent keyEvent,
  }) {
    if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
      return ExecutionInstruction.continueExecution;
    }

    final key = keyEvent.logicalKey;

    if (key == LogicalKeyboardKey.escape && _activePopover != _ComposerPopoverKind.none) {
      setState(() => _activePopover = _ComposerPopoverKind.none);
      return ExecutionInstruction.haltExecution;
    }

    if (key == LogicalKeyboardKey.slash && HardwareKeyboard.instance.isMetaPressed) {
      setState(() {
        _activePopover = _activePopover == _ComposerPopoverKind.model
            ? _ComposerPopoverKind.none
            : _ComposerPopoverKind.model;
      });
      return ExecutionInstruction.haltExecution;
    }

    if (_activePopover == _ComposerPopoverKind.mention) {
      final items = widget.controller.mentionCandidates(_triggerQuery).take(8).toList(growable: false);
      if (items.isNotEmpty) {
        if (key == LogicalKeyboardKey.arrowDown) {
          setState(() => _autocompleteIndex = (_autocompleteIndex + 1) % items.length);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.arrowUp) {
          setState(() => _autocompleteIndex = (_autocompleteIndex - 1 + items.length) % items.length);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.tab) {
          _selectMention(items[_autocompleteIndex.clamp(0, items.length - 1)]);
          return ExecutionInstruction.haltExecution;
        }
      }
    }

    if (_activePopover == _ComposerPopoverKind.slash) {
      final items = widget.controller.slashCommandCandidates(_triggerQuery).take(8).toList(growable: false);
      if (items.isNotEmpty) {
        if (key == LogicalKeyboardKey.arrowDown) {
          setState(() => _autocompleteIndex = (_autocompleteIndex + 1) % items.length);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.arrowUp) {
          setState(() => _autocompleteIndex = (_autocompleteIndex - 1 + items.length) % items.length);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.tab) {
          _selectSlashCommand(items[_autocompleteIndex.clamp(0, items.length - 1)]);
          return ExecutionInstruction.haltExecution;
        }
      }
    }

    // Enter sends, Shift+Enter inserts newline
    if (key == LogicalKeyboardKey.enter) {
      final isShift = HardwareKeyboard.instance.isShiftPressed;
      if (!isShift) {
        _submit();
        return ExecutionInstruction.haltExecution;
      }
    }

    return ExecutionInstruction.continueExecution;
  }

  Widget? _buildActivePopover() {
    switch (_activePopover) {
      case _ComposerPopoverKind.none:
        return null;
      case _ComposerPopoverKind.mention:
        final items = widget.controller.mentionCandidates(_triggerQuery);
        return AntigravityMentionPopover(
          items: items,
          query: _triggerQuery,
          selectedIndex: items.isEmpty ? 0 : _autocompleteIndex.clamp(0, items.length - 1),
          onSelect: _selectMention,
        );
      case _ComposerPopoverKind.slash:
        final items = widget.controller.slashCommandCandidates(_triggerQuery);
        return AntigravitySlashPopover(
          items: items,
          query: _triggerQuery,
          selectedIndex: items.isEmpty ? 0 : _autocompleteIndex.clamp(0, items.length - 1),
          onSelect: _selectSlashCommand,
        );
      case _ComposerPopoverKind.model:
        return AntigravityModelPickerPopover(
          selectedModel: widget.controller.selectedModel,
          reasoningEffort: widget.controller.reasoningEffort,
          onSelectModel: (m) {
            widget.controller.setModel(m);
            setState(() => _activePopover = _ComposerPopoverKind.none);
          },
          onSelectEffort: (e) {
            widget.controller.setReasoningEffort(e);
            setState(() => _activePopover = _ComposerPopoverKind.none);
          },
        );
      case _ComposerPopoverKind.permissions:
        return AntigravityPermissionsPopover(
          selectedPreset: widget.controller.permissionPreset,
          onSelectPreset: (p) {
            widget.controller.setPermissionPreset(p);
            setState(() => _activePopover = _ComposerPopoverKind.none);
          },
        );
      case _ComposerPopoverKind.addContext:
        return AntigravityAddContextPopover(
          onInsertMention: () {
            setState(() => _activePopover = _ComposerPopoverKind.none);
            _insertCharacterAtCaret("@");
          },
          onInsertSlash: () {
            setState(() => _activePopover = _ComposerPopoverKind.none);
            _insertSlashTrigger();
          },
          onAttachFile: (filename) {
            widget.controller.addAttachment(filename);
            setState(() => _activePopover = _ComposerPopoverKind.none);
          },
        );
      case _ComposerPopoverKind.pendingComments:
        if (widget.controller.pendingComments.isEmpty) {
          return null;
        }
        return AntigravityPendingCommentsPopover(
          comments: widget.controller.pendingComments,
          onOpenTarget: (comment) {
            if (widget.controller.artifactById(comment.targetId) != null) {
              widget.controller.openArtifactTab(comment.targetId);
            } else {
              widget.controller.openReviewTab();
            }
            setState(() => _activePopover = _ComposerPopoverKind.none);
          },
          onDeleteComment: (id) {
            widget.controller.deleteInlineComment(id);
            if (widget.controller.pendingComments.isEmpty) {
              setState(() => _activePopover = _ComposerPopoverKind.none);
            }
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final pendingComments = c.pendingComments;
    final pendingQuotes = c.pendingQuotes;
    final pendingAttachments = c.pendingAttachments;
    final hasDockedContextChips = pendingQuotes.isNotEmpty || pendingAttachments.isNotEmpty;
    final popover = _buildActivePopover();

    final Widget? alignedPopover = popover == null
        ? null
        : switch (_activePopover) {
            _ComposerPopoverKind.model => Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 34, bottom: 8),
                  child: popover,
                ),
              ),
            _ComposerPopoverKind.permissions => Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 36, bottom: 8),
                  child: popover,
                ),
              ),
            _ComposerPopoverKind.addContext || _ComposerPopoverKind.pendingComments => Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: popover,
                ),
              ),
            _ => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: popover,
              ),
          };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (alignedPopover != null) Flexible(child: alignedPopover),
        // Docked quote / file-attachment chips ONLY (never `@`-mentions or `/` slash commands)
        if (hasDockedContextChips)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < pendingQuotes.length; i++)
                  _RemovableContextChip(
                    key: Key("antigravity_composer_quote_chip_$i"),
                    removeKey: Key("antigravity_composer_quote_remove_$i"),
                    tooltip: pendingQuotes[i].quotedText,
                    maxWidth: 420,
                    icon: const Icon(Icons.format_quote_rounded, size: 13.5, color: AntigravityColors.textSecondary),
                    label: pendingQuotes[i].sourceLabel.trim().isEmpty
                        ? '"${_truncate(pendingQuotes[i].quotedText, 54)}"'
                        : '${pendingQuotes[i].sourceLabel}: "${_truncate(pendingQuotes[i].quotedText, 44)}"',
                    onRemove: () => c.removeQuotedContext(pendingQuotes[i].id),
                  ),
                for (final attachment in pendingAttachments)
                  _RemovableContextChip(
                    icon: const Icon(Icons.image_outlined, size: 13, color: AntigravityColors.textSecondary),
                    label: attachment,
                    onRemove: () => c.removeAttachment(attachment),
                  ),
              ],
            ),
          ),
        // Outer dark dock (`617x91`, `r=16`, 5px inset around inner card) + Inner composer card (`607x81`, `r=12`)
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AntigravityColors.composerOuterDock,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: AntigravityColors.composerSurface,
              borderRadius: BorderRadius.circular(AntigravityLayout.composerRadius),
              border: Border.all(
                color: _focusNode.hasFocus ? const Color(0xFF34343B) : const Color(0xFF212128),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Integrated `N Comment(s)` header band INSIDE the top of the composer (`S10`, `S11`)
                if (pendingComments.isNotEmpty)
                  InkWell(
                    key: const Key("antigravity_composer_comments_chip"),
                    onTap: () {
                      setState(() {
                        _activePopover = _activePopover == _ComposerPopoverKind.pendingComments
                            ? _ComposerPopoverKind.none
                            : _ComposerPopoverKind.pendingComments;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
                      decoration: const BoxDecoration(
                        border: Border(bottom: BorderSide(color: Color(0xFF22222A))),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 13.5,
                            color: AntigravityColors.textSecondary,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            "${pendingComments.length} ${pendingComments.length == 1 ? 'Comment' : 'Comments'}",
                            style: const TextStyle(
                              color: AntigravityColors.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(7, widget.compact ? 8 : 10, 5, 5),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Full-width SuperEditor text surface (`x=285..868`, `y=985..1013`)
                      Padding(
                        padding: const EdgeInsets.only(left: 5, right: 6),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: widget.compact ? 24 : 28,
                            maxHeight: widget.compact ? 96 : 160,
                          ),
                          child: SuperEditor(
                            key: const Key("antigravity_composer_editor"),
                            editor: _editor,
                            focusNode: _focusNode,
                            inputRole: "antigravity_composer_${identityHashCode(this)}",
                            scrollController: _composerScrollController,
                            shrinkWrap: true,
                            gestureMode: DocumentGestureMode.mouse,
                            stylesheet: buildAntigravityEditorStylesheet(isComposer: true),
                            selectionStyle: const SelectionStyles(
                              selectionColor: AntigravityColors.selectionHighlightBg,
                            ),
                            documentOverlayBuilders: const [
                              DefaultCaretOverlayBuilder(
                                caretStyle: CaretStyle(
                                  color: AntigravityColors.textPrimary,
                                  width: 1.5,
                                ),
                              ),
                            ],
                            keyboardActions: [
                              _handleComposerKey,
                              ...defaultKeyboardActions,
                            ],
                            componentBuilders: const [
                              HintComponentBuilder.plainText(
                                "Ask anything, @ to mention, / for actions",
                                hintTextStyle: TextStyle(
                                  color: Color(0xFF96979F),
                                  fontSize: AntigravityTypography.composerFontSize,
                                ),
                              ),
                              AntigravityDocumentComponentBuilder(),
                              ...defaultComponentBuilders,
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Bottom action toolbar (`height: 32`, `y=1021..1053`):
                      // Left: `[+]` (`26x26`) + `Gemini 4 Neon Medium ^`
                      // Right: `[🔒 Default ^]` + `[→]` (`32x32` circular send button)
                      SizedBox(
                        height: 32,
                        child: Row(
                          children: [
                            // `+` Add Context (`26x26` at `x=281..307`)
                            _ComposerToolbarIconButton(
                              key: const Key("antigravity_composer_add_context"),
                              icon: Icons.add_rounded,
                              tooltip: "Add context (@, /, screenshot)",
                              isActive: _activePopover == _ComposerPopoverKind.addContext,
                              onTap: () {
                                setState(() {
                                  _activePopover = _activePopover == _ComposerPopoverKind.addContext
                                      ? _ComposerPopoverKind.none
                                      : _ComposerPopoverKind.addContext;
                                });
                              },
                            ),
                            const SizedBox(width: 3),
                            // Model + Effort picker (`x=310..470`, `height: 26`)
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _ComposerDropdownButton(
                                  key: const Key("antigravity_composer_model_picker"),
                                  isActive: _activePopover == _ComposerPopoverKind.model,
                                  onTap: () {
                                    setState(() {
                                      _activePopover = _activePopover == _ComposerPopoverKind.model
                                          ? _ComposerPopoverKind.none
                                          : _ComposerPopoverKind.model;
                                    });
                                  },
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          c.selectedModel.displayName,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFFD7D8E2),
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        c.reasoningEffort.label,
                                        style: const TextStyle(
                                          color: Color(0xFF9A9BA5),
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Icon(
                                        _activePopover == _ComposerPopoverKind.model
                                            ? Icons.keyboard_arrow_down_rounded
                                            : Icons.keyboard_arrow_up_rounded,
                                        size: 14,
                                        color: AntigravityColors.textMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // Right-aligned Permissions preset picker (`🔒 Default ^`, `height: 26`)
                            _ComposerDropdownButton(
                              key: const Key("antigravity_composer_permissions_picker"),
                              isActive: _activePopover == _ComposerPopoverKind.permissions,
                              onTap: () {
                                setState(() {
                                  _activePopover = _activePopover == _ComposerPopoverKind.permissions
                                      ? _ComposerPopoverKind.none
                                      : _ComposerPopoverKind.permissions;
                                });
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    switch (c.permissionPreset) {
                                      PermissionPreset.requestReview => Icons.visibility_outlined,
                                      PermissionPreset.defaultMode => Icons.lock_outline_rounded,
                                      PermissionPreset.auto => Icons.shield_outlined,
                                      PermissionPreset.turbo => Icons.gpp_maybe_outlined,
                                    },
                                    size: 13,
                                    color: AntigravityColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    c.permissionPreset.label,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFBCBDC6),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  Icon(
                                    _activePopover == _ComposerPopoverKind.permissions
                                        ? Icons.keyboard_arrow_down_rounded
                                        : Icons.keyboard_arrow_up_rounded,
                                    size: 14,
                                    color: AntigravityColors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            // `32x32` circular Send button (`x=846..878`, `y=1021..1053`)
                            Tooltip(
                              message: _hasSendableContent ? "Send (Enter)" : "Send",
                              child: InkWell(
                                key: const Key("antigravity_composer_send_button"),
                                borderRadius: BorderRadius.circular(16),
                                onTap: _hasSendableContent ? _submit : null,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: _hasSendableContent
                                        ? AntigravityColors.primaryBlue
                                        : const Color(0xFF26262B),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: _hasSendableContent
                                        ? AntigravityColors.textPrimary
                                        : const Color(0xFF9A9BA4),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Compact floating composer pill shown at the bottom-center when the side panel is maximized (`S04`).
class AntigravityFloatingComposerPill extends StatefulWidget {
  const AntigravityFloatingComposerPill({
    super.key,
    required this.controller,
  });

  final AntigravityWorkspaceController controller;

  @override
  State<AntigravityFloatingComposerPill> createState() => _AntigravityFloatingComposerPillState();
}

class _AntigravityFloatingComposerPillState extends State<AntigravityFloatingComposerPill> {
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _send() {
    final text = _textController.text.trim();
    if (text.isEmpty && widget.controller.pendingComments.isEmpty) {
      return;
    }
    _textController.clear();
    widget.controller.submitPrompt(text: text);
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = widget.controller.pendingComments.length;
    return Container(
      width: 520,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AntigravityColors.composerSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AntigravityColors.hairlineBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0xAA000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          if (pendingCount > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AntigravityColors.selectionHighlightBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "$pendingCount ${pendingCount == 1 ? 'Comment' : 'Comments'}",
                style: const TextStyle(
                  color: AntigravityColors.textPrimary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: TextField(
              key: const Key("antigravity_floating_composer_input"),
              controller: _textController,
              onSubmitted: (_) => _send(),
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: AntigravityColors.textPrimary, fontSize: 13.5),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: "Ask anything…",
                hintStyle: TextStyle(color: AntigravityColors.textMuted, fontSize: 13.5),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: "Restore Split View (⌘⇧M)",
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: widget.controller.toggleMaximizeSidePanel,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_fullscreen_rounded, size: 15, color: AntigravityColors.textMuted),
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _send,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: (_textController.text.trim().isNotEmpty || pendingCount > 0)
                    ? AntigravityColors.primaryBlue
                    : AntigravityColors.textPrimary,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: (_textController.text.trim().isNotEmpty || pendingCount > 0)
                    ? const Icon(Icons.arrow_upward_rounded, size: 15, color: AntigravityColors.textPrimary)
                    : const VoiceOrbIcon(size: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemovableContextChip extends StatelessWidget {
  const _RemovableContextChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onRemove,
    this.removeKey,
    this.tooltip,
    this.maxWidth = 260,
  });

  final Widget icon;
  final String label;
  final VoidCallback onRemove;
  final Key? removeKey;
  final String? tooltip;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AntigravityColors.hairlineBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AntigravityColors.textBody,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                fontFamily: AntigravityTypography.sansFamily,
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            key: removeKey,
            borderRadius: BorderRadius.circular(6),
            onTap: onRemove,
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(Icons.close_rounded, size: 13, color: AntigravityColors.textMuted),
            ),
          ),
        ],
      ),
    );
    final tip = tooltip;
    if (tip != null && tip.isNotEmpty) {
      return Tooltip(message: tip, child: chip);
    }
    return chip;
  }
}

class _ComposerToolbarIconButton extends StatelessWidget {
  const _ComposerToolbarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: isActive ? AntigravityColors.popoverHoverRow : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            size: 15,
            color: isActive ? AntigravityColors.textPrimary : AntigravityColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ComposerDropdownButton extends StatelessWidget {
  const _ComposerDropdownButton({
    super.key,
    required this.isActive,
    required this.onTap,
    required this.child,
  });

  final bool isActive;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: isActive ? AntigravityColors.popoverHoverRow : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Center(
          widthFactor: 1.0,
          child: child,
        ),
      ),
    );
  }
}
