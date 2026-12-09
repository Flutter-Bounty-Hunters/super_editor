import "package:bear/domain/bear_note.dart";
import "package:bear/editor/bear_attributions.dart";
import "package:bear/editor/bear_components.dart";
import "package:bear/editor/bear_editor_commands.dart";
import "package:bear/editor/bear_emoji_autocomplete.dart";
import "package:bear/editor/bear_formatting_bar.dart";
import "package:bear/editor/bear_keyboard_actions.dart";
import "package:bear/editor/bear_overlays.dart";
import "package:bear/editor/bear_reactions.dart";
import "package:bear/editor/bear_rich_nodes.dart";
import "package:bear/editor/bear_stylesheet.dart";
import "package:bear/editor/bear_top_toolbar.dart";
import "package:bear/theme/bear_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Bear 3.0.7 Editor Pane combining [SuperEditor], the auto-hiding top-right Liquid Glass
/// capsule, the toggleable bottom Formatting Bar, live Markdown Hide/Reveal, and `:emoji` autocomplete.
class BearEditorPane extends StatefulWidget {
  const BearEditorPane({
    super.key,
    required this.note,
    required this.paneMode,
    required this.isDarkTheme,
    required this.onNoteContentChanged,
    required this.onNewNote,
    required this.onTogglePin,
    required this.onChangePaneMode,
    required this.onToggleTheme,
    required this.onTrashNote,
  });

  final BearNote note;
  final BearPaneMode paneMode;
  final bool isDarkTheme;
  final VoidCallback onNoteContentChanged;
  final VoidCallback onNewNote;
  final VoidCallback onTogglePin;
  final ValueChanged<BearPaneMode> onChangePaneMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onTrashNote;

  @override
  State<BearEditorPane> createState() => _BearEditorPaneState();
}

class _BearEditorPaneState extends State<BearEditorPane> {
  late MutableDocumentComposer _composer;
  late Editor _editor;
  late BearMarkdownRevealController _revealController;
  final _editorFocusNode = FocusNode();
  final _scrollController = ScrollController();

  var _isTopToolbarVisible = true;
  var _isFormattingBarVisible = false;
  var _isInfoPopoverVisible = false;

  // `:emoji` autocomplete state (`S20`)
  BearEmojiTrigger? _emojiTrigger;
  List<BearEmojiEntry> _emojiMatches = const [];
  var _emojiSelectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _initEditorForNote(widget.note);
  }

  @override
  void didUpdateWidget(BearEditorPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note.id != widget.note.id) {
      _revealController
        ..collapseAll()
        ..dispose();
      _composer.dispose();
      _initEditorForNote(widget.note);
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      _isInfoPopoverVisible = false;
      _emojiTrigger = null;
      _emojiMatches = const [];
      _emojiSelectedIndex = 0;
    }
  }

  void _initEditorForNote(BearNote note) {
    _composer = MutableDocumentComposer();
    _editor = Editor(
      editables: {
        Editor.documentKey: note.document,
        Editor.composerKey: _composer,
      },
      requestHandlers: List.from(defaultRequestHandlers),
      reactionPipeline: [
        const BearPipeTableConversionReaction(),
        const BearTodoConversionReaction(),
        const BearCodeBlockConversionReaction(),
        const BearInlineMarkdownReaction(),
        const BearTagReaction(),
        ...defaultEditorReactions,
      ],
      isHistoryEnabled: true,
    )..addListener(FunctionalEditListener(_onEditorChange));

    _revealController = BearMarkdownRevealController(editor: _editor);
  }

  @override
  void dispose() {
    _revealController
      ..collapseAll()
      ..dispose();
    _composer.dispose();
    _editorFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onEditorChange(List<EditEvent> changeList) {
    var hasContentChange = false;
    for (final change in changeList) {
      if (change is SelectionChangeEvent || change is ComposingRegionChangeEvent) {
        continue;
      }
      hasContentChange = true;
      break;
    }

    _updateEmojiTrigger();

    if (hasContentChange) {
      widget.onNoteContentChanged();
      if (_isTopToolbarVisible && mounted) {
        setState(() {
          _isTopToolbarVisible = false;
        });
      }
    }
  }

  void _updateEmojiTrigger() {
    final selection = _composer.selection;
    BearEmojiTrigger? nextTrigger;
    List<BearEmojiEntry> nextMatches = const [];

    if (selection != null && selection.isCollapsed && selection.extent.nodePosition is TextNodePosition) {
      final node = widget.note.document.getNodeById(selection.extent.nodeId);
      if (node is TextNode &&
          !(node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution)) {
        final offset = (selection.extent.nodePosition as TextNodePosition).offset;
        final text = node.text.toPlainText();
        if (offset >= 2 && offset <= text.length) {
          final prefix = text.substring(0, offset);
          final match = RegExp(r"(?:^|\s):([a-zA-Z0-9_]{2,})$").firstMatch(prefix);
          if (match != null) {
            final query = match.group(1)!;
            final colonOffset = offset - query.length - 1;
            final matches = searchBearEmojis(query);
            if (matches.isNotEmpty) {
              nextTrigger = BearEmojiTrigger(
                nodeId: node.id,
                colonOffset: colonOffset,
                endOffset: offset,
                query: query,
              );
              nextMatches = matches;
            }
          }
        }
      }
    }

    if (nextTrigger?.query != _emojiTrigger?.query ||
        nextTrigger?.nodeId != _emojiTrigger?.nodeId ||
        nextMatches.length != _emojiMatches.length) {
      if (mounted) {
        setState(() {
          _emojiTrigger = nextTrigger;
          _emojiMatches = nextMatches;
          _emojiSelectedIndex = 0;
        });
      }
    }
  }

  void _selectEmoji(BearEmojiEntry entry) {
    final trigger = _emojiTrigger;
    if (trigger == null) {
      return;
    }
    setState(() {
      _emojiTrigger = null;
      _emojiMatches = const [];
      _emojiSelectedIndex = 0;
    });
    BearEditorCommands.replaceEmojiTrigger(_editor, trigger, entry);
  }

  bool _handleEmojiPopoverKey(KeyDownEvent event) {
    if (_emojiTrigger == null || _emojiMatches.isEmpty) {
      return false;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _emojiSelectedIndex = (_emojiSelectedIndex + 1) % _emojiMatches.length;
      });
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _emojiSelectedIndex = (_emojiSelectedIndex - 1 + _emojiMatches.length) % _emojiMatches.length;
      });
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.tab) {
      _selectEmoji(_emojiMatches[_emojiSelectedIndex]);
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      setState(() {
        _emojiTrigger = null;
        _emojiMatches = const [];
        _emojiSelectedIndex = 0;
      });
      return true;
    }
    return false;
  }

  void _showTopToolbar() {
    if (_isTopToolbarVisible) {
      return;
    }
    setState(() {
      _isTopToolbarVisible = true;
    });
  }

  void _toggleFormattingBar() {
    setState(() {
      _isFormattingBarVisible = !_isFormattingBarVisible;
    });
  }

  void _toggleInfoPopover() {
    setState(() {
      _isInfoPopoverVisible = !_isInfoPopoverVisible;
    });
  }

  Future<void> _openEditLinkDialog({BearLinkPreviewNode? existingPreview}) async {
    final selection = _composer.selection;
    var initialTitle = existingPreview?.title ?? "";
    var initialUrl = existingPreview?.url ?? "";
    final showPreview = existingPreview != null;

    if (existingPreview == null && selection != null && !selection.isCollapsed) {
      final normalized = selection.normalize(widget.note.document);
      final node = widget.note.document.getNodeById(normalized.start.nodeId);
      if (node is TextNode && normalized.start.nodeId == normalized.end.nodeId) {
        final start = (normalized.start.nodePosition as TextNodePosition).offset;
        final end = (normalized.end.nodePosition as TextNodePosition).offset;
        initialTitle = node.text.toPlainText().substring(start, end);
        final existingLink = node.text
            .getAttributionSpansInRange(
              attributionFilter: (a) => a is LinkAttribution,
              range: SpanRange(start, (end - 1).clamp(start, node.text.length - 1)),
            )
            .firstOrNull;
        if (existingLink != null && existingLink.attribution is LinkAttribution) {
          initialUrl = (existingLink.attribution as LinkAttribution).plainTextUri;
        }
      }
    }

    // Smart clipboard URL detection (Bear UX spec).
    if (initialUrl.isEmpty) {
      try {
        final clip = await Clipboard.getData(Clipboard.kTextPlain);
        final clipText = clip?.text?.trim() ?? "";
        if (clipText.startsWith("http://") || clipText.startsWith("https://")) {
          initialUrl = clipText;
        }
      } catch (_) {
        // Ignore clipboard errors in headless/test environments.
      }
    }

    if (!mounted) {
      return;
    }
    final theme = BearTheme.of(context);
    final result = await showDialog<({String title, String url, bool showPreview})>(
      context: context,
      builder: (_) => _BearEditLinkDialog(
        theme: theme,
        initialTitle: initialTitle,
        initialUrl: initialUrl,
        initialShowPreview: showPreview,
      ),
    );

    if (result == null) {
      return;
    }
    if (existingPreview != null) {
      if (result.showPreview && result.url.trim().isNotEmpty) {
        BearEditorCommands.updateLinkPreview(
          _editor,
          nodeId: existingPreview.id,
          title: result.title,
          url: result.url,
        );
      } else {
        BearEditorCommands.convertLinkPreviewToInlineLink(
          _editor,
          nodeId: existingPreview.id,
          title: result.title,
          url: result.url,
        );
      }
    } else if (result.showPreview && result.url.trim().isNotEmpty) {
      BearEditorCommands.insertLinkPreview(
        _editor,
        title: result.title,
        url: result.url,
      );
    } else {
      BearEditorCommands.applyLink(
        _editor,
        title: result.title,
        url: result.url,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = BearTheme.of(context);

    return Listener(
      onPointerHover: (_) => _showTopToolbar(),
      onPointerMove: (_) => _showTopToolbar(),
      behavior: HitTestBehavior.translucent,
      child: ColoredBox(
        color: theme.editorBackground,
        child: Stack(
          children: [
            Positioned.fill(
              child: SuperEditor(
                key: ValueKey("bear_editor_${widget.note.id}"),
                editor: _editor,
                focusNode: _editorFocusNode,
                scrollController: _scrollController,
                stylesheet: buildBearStylesheet(theme),
                customStylePhases: [
                  CustomUnderlineStyler(),
                ],
                selectionStyle: SelectionStyles(
                  selectionColor: theme.selectionColor,
                ),
                contentTapDelegateFactories: [
                  (editContext) => _BearFootnoteTapDelegate(editor: _editor),
                ],
                componentBuilders: buildBearComponentBuilders(
                  editor: _editor,
                  theme: theme,
                  onEditLinkPreview: (node) => _openEditLinkDialog(existingPreview: node),
                ),
                documentUnderlayBuilders: [
                  BearInlinePillUnderlayBuilder(theme: theme),
                ],
                documentOverlayBuilders: [
                  const SuperEditorIosHandlesDocumentLayerBuilder(),
                  const SuperEditorAndroidHandlesDocumentLayerBuilder(),
                  DefaultCaretOverlayBuilder(
                    caretStyle: CaretStyle(
                      width: BearThemeData.caretWidth,
                      color: theme.accent,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                  BearLinkPencilOverlayBuilder(theme: theme),
                ],
                keyboardActions: buildBearKeyboardActions(
                  onNewNote: widget.onNewNote,
                  onOpenLinkDialog: _openEditLinkDialog,
                  onChangePaneMode: widget.onChangePaneMode,
                  onEmojiPopoverKeyEvent: _handleEmojiPopoverKey,
                ),
              ),
            ),

            // Top-right Liquid Glass capsule (`BIU | ⓘ | ⋮`)
            Positioned(
              top: BearThemeData.topPillTopInset,
              right: BearThemeData.topPillRightInset,
              child: BearTopToolbar(
                isVisible: _isTopToolbarVisible,
                isFormattingBarVisible: _isFormattingBarVisible,
                isPinned: widget.note.isPinned,
                paneMode: widget.paneMode,
                isDarkTheme: widget.isDarkTheme,
                onToggleFormattingBar: _toggleFormattingBar,
                onToggleInfoPanel: _toggleInfoPopover,
                onTogglePin: widget.onTogglePin,
                onChangePaneMode: widget.onChangePaneMode,
                onToggleTheme: widget.onToggleTheme,
                onTrashNote: widget.onTrashNote,
              ),
            ),

            // Quick Info Panel Preview Popover (full 3-tab Stats / ToC / Backlinks in Slice 3)
            if (_isInfoPopoverVisible)
              Positioned(
                top: BearThemeData.topPillTopInset + BearThemeData.topPillHeight + 8,
                right: BearThemeData.topPillRightInset,
                child: _QuickInfoCard(
                  note: widget.note,
                  theme: theme,
                  onClose: () => setState(() => _isInfoPopoverVisible = false),
                ),
              ),

            // `:emoji` Autocomplete Popover (`S20`)
            if (_emojiTrigger != null && _emojiMatches.isNotEmpty)
              Positioned(
                left: 64,
                bottom: _isFormattingBarVisible ? 68 : 24,
                child: BearEmojiAutocompletePopover(
                  query: _emojiTrigger!.query,
                  matches: _emojiMatches,
                  selectedIndex: _emojiSelectedIndex,
                  theme: theme,
                  onSelect: _selectEmoji,
                ),
              ),

            // Bottom Formatting Bar (`S05`)
            AnimatedPositioned(
              left: 0,
              right: 0,
              bottom: _isFormattingBarVisible ? 16 : -64,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: IgnorePointer(
                ignoring: !_isFormattingBarVisible,
                child: BearFormattingBar(
                  editor: _editor,
                  onOpenLinkDialog: _openEditLinkDialog,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Handles tapping an inline Bear Footnote superscript (`¹`) to jump to its definition (`S19`).
class _BearFootnoteTapDelegate extends ContentTapDelegate {
  _BearFootnoteTapDelegate({required this.editor});

  final Editor editor;

  @override
  TapHandlingInstruction onTap(DocumentTapDetails details) {
    final pos = details.documentLayout.getDocumentPositionNearestToOffset(details.layoutOffset);
    if (pos == null || pos.nodePosition is! TextNodePosition) {
      return TapHandlingInstruction.continueHandling;
    }
    final node = editor.document.getNodeById(pos.nodeId);
    if (node is! TextNode || node is BearFootnoteDefinitionNode || node.text.isEmpty) {
      return TapHandlingInstruction.continueHandling;
    }
    final offset = (pos.nodePosition as TextNodePosition).offset.clamp(0, node.text.length - 1);
    final attrs = node.text.getAllAttributionsAt(offset);
    for (final attr in attrs) {
      if (attr is BearFootnoteRefAttribution) {
        BearEditorCommands.jumpToFootnoteDefinition(editor, attr.number);
        return TapHandlingInstruction.halt;
      }
    }
    return TapHandlingInstruction.continueHandling;
  }
}

class _QuickInfoCard extends StatelessWidget {
  const _QuickInfoCard({
    required this.note,
    required this.theme,
    required this.onClose,
  });

  final BearNote note;
  final BearThemeData theme;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    var words = 0;
    var chars = 0;
    var paragraphs = 0;
    for (final node in note.document) {
      if (node is TextNode) {
        final text = node.text.toPlainText().trim();
        if (text.isNotEmpty) {
          paragraphs++;
          chars += text.length;
          words += text.split(RegExp(r"\s+")).where((w) => w.isNotEmpty).length;
        }
      }
    }
    final readMinutes = (words / 200).ceil().clamp(1, 999);

    return Container(
      key: const Key("bear_quick_info_popover"),
      width: 248,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.popoverBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                "Statistics",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: theme.headingText),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onClose,
                child: Icon(Icons.close, size: 15, color: theme.secondaryText),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _statTile("Words", "$words")),
              const SizedBox(width: 8),
              Expanded(child: _statTile("Characters", "$chars")),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _statTile("Paragraphs", "$paragraphs")),
              const SizedBox(width: 8),
              Expanded(child: _statTile("Read Time", "${readMinutes}m")),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.codeBlockBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.headingText),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: theme.secondaryText),
          ),
        ],
      ),
    );
  }
}

class _BearEditLinkDialog extends StatefulWidget {
  const _BearEditLinkDialog({
    required this.theme,
    required this.initialTitle,
    required this.initialUrl,
    required this.initialShowPreview,
  });

  final BearThemeData theme;
  final String initialTitle;
  final String initialUrl;
  final bool initialShowPreview;

  @override
  State<_BearEditLinkDialog> createState() => _BearEditLinkDialogState();
}

class _BearEditLinkDialogState extends State<_BearEditLinkDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _urlController;
  late bool _showPreview;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _urlController = TextEditingController(text: widget.initialUrl);
    _showPreview = widget.initialShowPreview;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop((
      title: _titleController.text,
      url: _urlController.text,
      showPreview: _showPreview,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return AlertDialog(
      key: const Key("bear_edit_link_dialog"),
      backgroundColor: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.cardBorder),
      ),
      title: Center(
        child: Text(
          "Edit Link",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.headingText),
        ),
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key("bear_link_title_field"),
              controller: _titleController,
              cursorColor: theme.accent,
              style: TextStyle(fontSize: 13.5, color: theme.bodyText),
              decoration: InputDecoration(
                hintText: "Title",
                hintStyle: TextStyle(fontSize: 13, color: theme.mutedSyntaxText),
                filled: true,
                fillColor: theme.codeBlockBackground,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.accent.withValues(alpha: 0.7), width: 1.8),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key("bear_link_url_field"),
              controller: _urlController,
              autofocus: true,
              cursorColor: theme.accent,
              style: TextStyle(fontSize: 13.5, color: theme.bodyText),
              decoration: InputDecoration(
                hintText: "https://bear.app",
                hintStyle: TextStyle(fontSize: 13, color: theme.mutedSyntaxText),
                filled: true,
                fillColor: theme.codeBlockBackground,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.accent.withValues(alpha: 0.7), width: 1.8),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    key: const Key("bear_link_show_preview_checkbox"),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _showPreview = !_showPreview),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: _showPreview ? theme.accent : theme.codeBlockBackground,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: _showPreview ? theme.accent : theme.cardBorder,
                            ),
                          ),
                          child: _showPreview
                              ? const Icon(Icons.check, size: 12, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            "Show Preview",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: theme.bodyText),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: theme.codeBlockBackground,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text("Cancel", style: TextStyle(fontSize: 13, color: theme.bodyText)),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key("bear_link_done_button"),
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.accent,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
                  ),
                  onPressed: _submit,
                  child: const Text("Done", style: TextStyle(fontSize: 13, color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
