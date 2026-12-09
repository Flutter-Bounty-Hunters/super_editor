import "package:bear/domain/bear_note.dart";
import "package:bear/editor/bear_components.dart";
import "package:bear/editor/bear_editor_commands.dart";
import "package:bear/editor/bear_formatting_bar.dart";
import "package:bear/editor/bear_keyboard_actions.dart";
import "package:bear/editor/bear_overlays.dart";
import "package:bear/editor/bear_reactions.dart";
import "package:bear/editor/bear_stylesheet.dart";
import "package:bear/editor/bear_top_toolbar.dart";
import "package:bear/theme/bear_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Bear 3.0.7 Editor Pane combining [SuperEditor], the auto-hiding top-right Liquid Glass
/// capsule, the toggleable bottom Formatting Bar, and live Markdown Hide/Reveal.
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
  String? _statusToast;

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

    if (hasContentChange) {
      widget.onNoteContentChanged();
      if (_isTopToolbarVisible && mounted) {
        setState(() {
          _isTopToolbarVisible = false;
        });
      }
    }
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

  void _showComingSoonToast(String label) {
    setState(() => _statusToast = label);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted && _statusToast == label) {
        setState(() => _statusToast = null);
      }
    });
  }

  Future<void> _openEditLinkDialog() async {
    final selection = _composer.selection;
    var initialTitle = "";
    var initialUrl = "";

    if (selection != null && !selection.isCollapsed) {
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
    final titleController = TextEditingController(text: initialTitle);
    final urlController = TextEditingController(text: initialUrl);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: theme.popoverBackground,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.cardBorder),
          ),
          title: Text(
            "Edit Link",
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.headingText),
          ),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key("bear_link_title_field"),
                  controller: titleController,
                  style: TextStyle(fontSize: 13, color: theme.bodyText),
                  decoration: InputDecoration(
                    labelText: "Title",
                    labelStyle: TextStyle(fontSize: 12, color: theme.secondaryText),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key("bear_link_url_field"),
                  controller: urlController,
                  autofocus: true,
                  style: TextStyle(fontSize: 13, color: theme.bodyText),
                  decoration: InputDecoration(
                    labelText: "URL",
                    hintText: "https://bear.app",
                    labelStyle: TextStyle(fontSize: 12, color: theme.secondaryText),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  onSubmitted: (_) => Navigator.of(dialogContext).pop(true),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text("Cancel", style: TextStyle(color: theme.secondaryText)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: theme.accent),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text("Done", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      BearEditorCommands.applyLink(
        _editor,
        title: titleController.text,
        url: urlController.text,
      );
    }

    titleController.dispose();
    urlController.dispose();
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
                componentBuilders: buildBearComponentBuilders(
                  editor: _editor,
                  theme: theme,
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
                  onFeatureComingSoon: _showComingSoonToast,
                ),
              ),
            ),

            // Subtle non-blocking toast for upcoming Slice 2 actions
            if (_statusToast != null)
              Positioned(
                bottom: _isFormattingBarVisible ? 70 : 20,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.sidebarBackground.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      "Coming in $_statusToast",
                      style: TextStyle(fontSize: 12, color: theme.sidebarText),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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
