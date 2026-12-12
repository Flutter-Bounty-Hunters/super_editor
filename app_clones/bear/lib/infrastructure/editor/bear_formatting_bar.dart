import "package:bear/infrastructure/editor/bear_editor_commands.dart";
import "package:bear/infrastructure/editor/components/bear_callout_component.dart";
import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Bear 3.0.7 bottom Formatting Bar (`S05`):
/// Exact 10 icons grouped into 3 clusters:
///   1. Structure: `H⌄` · `[✓]` · `•≡⌄`
///   2. Inline Style: `B` · `I` · `[Highlighter]`
///   3. Insert & More: `[Link]` · `[Table]` · `[Photo]` · `⋮`
class BearFormattingBar extends StatefulWidget {
  const BearFormattingBar({
    super.key,
    required this.editor,
    required this.onOpenLinkDialog,
    this.onToggleFold,
  });

  final Editor editor;
  final VoidCallback onOpenLinkDialog;
  final VoidCallback? onToggleFold;

  @override
  State<BearFormattingBar> createState() => _BearFormattingBarState();
}

class _BearFormattingBarState extends State<BearFormattingBar> {
  late FunctionalEditListener _editListener;

  @override
  void initState() {
    super.initState();
    _editListener = FunctionalEditListener(_onEditorChanged);
    _attachEditor(widget.editor);
  }

  @override
  void didUpdateWidget(BearFormattingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.editor != widget.editor) {
      _detachEditor(oldWidget.editor);
      _attachEditor(widget.editor);
    }
  }

  @override
  void dispose() {
    _detachEditor(widget.editor);
    super.dispose();
  }

  void _attachEditor(Editor editor) {
    editor.addListener(_editListener);
    editor.composer.selectionNotifier.addListener(_onComposerChanged);
    editor.composer.preferences.addListener(_onComposerChanged);
  }

  void _detachEditor(Editor editor) {
    editor.removeListener(_editListener);
    editor.composer.selectionNotifier.removeListener(_onComposerChanged);
    editor.composer.preferences.removeListener(_onComposerChanged);
  }

  void _scheduleRebuild() {
    if (!mounted) {
      return;
    }
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {});
        }
      });
      return;
    }
    setState(() {});
  }

  void _onEditorChanged(List<EditEvent> _) => _scheduleRebuild();

  void _onComposerChanged() => _scheduleRebuild();

  @override
  Widget build(BuildContext context) {
    final theme = BearTheme.of(context);
    final editor = widget.editor;

    final isBold = BearEditorCommands.isInlineAttributionActive(editor, boldAttribution);
    final isItalic = BearEditorCommands.isInlineAttributionActive(editor, italicsAttribution);
    final isHighlight = BearEditorCommands.isInlineAttributionActive(editor, bearHighlightAttribution);
    final isUnderline = BearEditorCommands.isInlineAttributionActive(editor, bearUnderlineAttribution);
    final isStrike = BearEditorCommands.isInlineAttributionActive(editor, strikethroughAttribution);
    final isInlineCode = BearEditorCommands.isInlineAttributionActive(editor, codeAttribution);

    final focusedNode = editor.composer.selection != null
        ? editor.document.getNodeById(editor.composer.selection!.extent.nodeId)
        : null;
    final activeHeadingLevel = focusedNode != null ? BearEditorCommands.headingLevelForNode(focusedNode) : null;
    final isTodo = focusedNode is TaskNode;
    final isList = focusedNode is ListItemNode;

    return Center(
      child: Container(
        key: const Key("bear_formatting_bar"),
            height: BearThemeData.formattingBarHeight,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: theme.formattingBarBackground,
              borderRadius: BorderRadius.circular(BearThemeData.formattingBarRadius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: theme.isDark ? 0.18 : 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                // --- Cluster 1: Structure (`H⌄`, `[✓]`, `•≡⌄`) ---
                _HeadingsDropdownButton(
                  theme: theme,
                  activeLevel: activeHeadingLevel,
                  onSelectHeading: (level) => BearEditorCommands.setHeadingLevel(editor, level),
                  onSelectNormal: () => BearEditorCommands.convertToParagraph(editor),
                ),
                const SizedBox(width: 10),
                _BarButton(
                  key: const Key("fmt_todo"),
                  tooltip: "Todo (⌘T)",
                  isActive: isTodo,
                  theme: theme,
                  onPressed: () => BearEditorCommands.toggleTodoBlock(editor),
                  child: _TodoBarGlyph(
                    color: isTodo ? theme.accent : theme.formattingBarIcon,
                  ),
                ),
                const SizedBox(width: 10),
                _ListsDropdownButton(
                  theme: theme,
                  isActive: isList,
                  onSelectUnordered: () => BearEditorCommands.toggleList(editor, ListItemType.unordered),
                  onSelectOrdered: () => BearEditorCommands.toggleList(editor, ListItemType.ordered),
                  onSelectBlockquote: () => BearEditorCommands.toggleBlockquote(editor),
                  onSelectCodeBlock: () => BearEditorCommands.toggleCodeBlock(editor),
                ),

                const SizedBox(width: 32),

                // --- Cluster 2: Inline Style (`B`, `I`, Highlighter) ---
                _BarButton(
                  key: const Key("fmt_bold"),
                  tooltip: "Bold (⌘B)",
                  isActive: isBold,
                  theme: theme,
                  onPressed: () => BearEditorCommands.toggleInlineAttribution(editor, boldAttribution),
                  child: Text(
                    "B",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isBold ? theme.accent : theme.formattingBarIcon,
                      height: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _BarButton(
                  key: const Key("fmt_italic"),
                  tooltip: "Italic (⌘I)",
                  isActive: isItalic,
                  theme: theme,
                  onPressed: () => BearEditorCommands.toggleInlineAttribution(editor, italicsAttribution),
                  child: Text(
                    "I",
                    style: TextStyle(
                      fontFamily: "Georgia",
                      fontFamilyFallback: BearThemeData.bodyFontFallback,
                      fontSize: 17,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w400,
                      color: isItalic ? theme.accent : theme.formattingBarIcon,
                      height: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _BarButton(
                  key: const Key("fmt_highlight"),
                  tooltip: "Highlight (⇧⌘M)",
                  isActive: isHighlight,
                  theme: theme,
                  onPressed: () => BearEditorCommands.toggleInlineAttribution(editor, bearHighlightAttribution),
                  child: _HighlighterBarGlyph(
                    strokeColor: theme.formattingBarIcon,
                    accentColor: theme.accent,
                  ),
                ),

                const SizedBox(width: 32),

                // --- Cluster 3: Insert & Overflow (`Link`, `Table`, `Photo`, `⋮`) ---
                _BarButton(
                  key: const Key("fmt_link"),
                  tooltip: "Insert Link (⌘K)",
                  isActive: false,
                  theme: theme,
                  onPressed: widget.onOpenLinkDialog,
                  child: Icon(
                    Icons.link,
                    size: 18,
                    color: theme.formattingBarIcon,
                  ),
                ),
                const SizedBox(width: 10),
                _BarButton(
                  key: const Key("fmt_table"),
                  tooltip: "Insert Table (⌥⌘T)",
                  isActive: false,
                  theme: theme,
                  onPressed: () => BearEditorCommands.insertTable(editor),
                  child: Icon(
                    Icons.table_chart_outlined,
                    size: 17,
                    color: theme.formattingBarIcon,
                  ),
                ),
                const SizedBox(width: 10),
                _AttachmentsMenuButton(
                  theme: theme,
                  onInsertImage: () => BearEditorCommands.insertMedia(
                    editor,
                    caption: "Grand Canyon National Park",
                    artworkKey: "grand_canyon",
                  ),
                  onInsertGif: () => BearEditorCommands.insertMedia(
                    editor,
                    caption: "Panda munching",
                    artworkKey: "panda_gif",
                    isGif: true,
                  ),
                  onInsertPdf: () => BearEditorCommands.insertPdfAttachment(editor),
                  onInsertLinkPreview: () => BearEditorCommands.insertLinkPreview(
                    editor,
                    title: "Bear website",
                    url: "https://bear.app",
                  ),
                ),
                const SizedBox(width: 6),
                _OverflowStylesButton(
                  theme: theme,
                  isUnderline: isUnderline,
                  isStrike: isStrike,
                  isInlineCode: isInlineCode,
                  onUnderline: () => BearEditorCommands.toggleInlineAttribution(editor, bearUnderlineAttribution),
                  onStrikethrough: () => BearEditorCommands.toggleInlineAttribution(editor, strikethroughAttribution),
                  onInlineCode: () => BearEditorCommands.toggleInlineAttribution(editor, codeAttribution),
                  onCodeBlock: () => BearEditorCommands.toggleCodeBlock(editor),
                  onHorizontalRule: () => BearEditorCommands.insertHorizontalRule(editor),
                  onFootnote: () => BearEditorCommands.insertFootnote(editor),
                  onInsertCallout: (type) => BearEditorCommands.insertCallout(editor, type),
                  onToggleFold: widget.onToggleFold,
                ),
              ],
            ),
          ),
        ),
      );
  }
}

class _BarButton extends StatefulWidget {
  const _BarButton({
    super.key,
    required this.tooltip,
    required this.isActive,
    required this.theme,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final bool isActive;
  final BearThemeData theme;
  final VoidCallback onPressed;
  final Widget child;

  @override
  State<_BarButton> createState() => _BarButtonState();
}

class _BarButtonState extends State<_BarButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: Container(
            height: 30,
            constraints: const BoxConstraints(minWidth: 30),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.isActive
                  ? widget.theme.accent.withValues(alpha: 0.14)
                  : _hovered
                      ? widget.theme.bodyText.withValues(alpha: 0.08)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _HeadingsDropdownButton extends StatelessWidget {
  const _HeadingsDropdownButton({
    required this.theme,
    required this.activeLevel,
    required this.onSelectHeading,
    required this.onSelectNormal,
  });

  final BearThemeData theme;
  final int? activeLevel;
  final ValueChanged<int> onSelectHeading;
  final VoidCallback onSelectNormal;

  @override
  Widget build(BuildContext context) {
    final color = activeLevel != null ? theme.accent : theme.formattingBarIcon;
    return PopupMenuButton<String>(
      key: const Key("fmt_headings"),
      tooltip: "Headings (⌘1–⌘6)",
      padding: EdgeInsets.zero,
      color: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.cardBorder),
      ),
      onSelected: (value) {
        if (value == "normal") {
          onSelectNormal();
        } else if (value.startsWith("h")) {
          final level = int.tryParse(value.substring(1));
          if (level != null) {
            onSelectHeading(level);
          }
        }
      },
      itemBuilder: (context) => [
        for (var i = 1; i <= 6; i++)
          PopupMenuItem<String>(
            value: "h$i",
            height: 30,
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: activeLevel == i ? Icon(Icons.check, size: 14, color: theme.accent) : null,
                ),
                Text(
                  "Heading $i",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: theme.bodyText,
                  ),
                ),
                const Spacer(),
                Text("⌘$i", style: TextStyle(fontSize: 12, color: theme.mutedSyntaxText)),
              ],
            ),
          ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: "normal",
          height: 30,
          child: Row(
            children: [
              const SizedBox(width: 18),
              Text("Normal Text", style: TextStyle(fontSize: 13, color: theme.bodyText)),
            ],
          ),
        ),
      ],
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: activeLevel != null ? theme.accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "H",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: color,
                height: 1.0,
              ),
            ),
            Icon(Icons.keyboard_arrow_down, size: 14, color: color),
          ],
        ),
      ),
    );
  }
}

class _ListsDropdownButton extends StatelessWidget {
  const _ListsDropdownButton({
    required this.theme,
    required this.isActive,
    required this.onSelectUnordered,
    required this.onSelectOrdered,
    required this.onSelectBlockquote,
    required this.onSelectCodeBlock,
  });

  final BearThemeData theme;
  final bool isActive;
  final VoidCallback onSelectUnordered;
  final VoidCallback onSelectOrdered;
  final VoidCallback onSelectBlockquote;
  final VoidCallback onSelectCodeBlock;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: const Key("fmt_lists"),
      tooltip: "Lists & Blocks",
      padding: EdgeInsets.zero,
      color: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.cardBorder),
      ),
      onSelected: (value) {
        switch (value) {
          case "unordered":
            onSelectUnordered();
          case "ordered":
            onSelectOrdered();
          case "quote":
            onSelectBlockquote();
          case "code_block":
            onSelectCodeBlock();
        }
      },
      itemBuilder: (context) => [
        _menuRow("unordered", "Bulleted List", "⌘L", Icons.format_list_bulleted),
        _menuRow("ordered", "Numbered List", "⇧⌘L", Icons.format_list_numbered),
        const PopupMenuDivider(height: 8),
        _menuRow("quote", "Quote", "⇧⌘T", Icons.format_quote),
        _menuRow("code_block", "Code Block", "^⌘C", Icons.code),
      ],
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? theme.accent.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _RedDotListGlyph(
              dotColor: theme.accent,
              lineColor: theme.formattingBarIcon,
            ),
            const SizedBox(width: 2),
            Icon(Icons.keyboard_arrow_down, size: 14, color: theme.formattingBarIcon),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuRow(String value, String label, String shortcut, IconData icon) {
    return PopupMenuItem<String>(
      value: value,
      height: 32,
      child: Row(
        children: [
          Icon(icon, size: 15, color: theme.secondaryText),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 13, color: theme.bodyText)),
          const Spacer(),
          const SizedBox(width: 14),
          Text(shortcut, style: TextStyle(fontSize: 12, color: theme.mutedSyntaxText)),
        ],
      ),
    );
  }
}

class _AttachmentsMenuButton extends StatelessWidget {
  const _AttachmentsMenuButton({
    required this.theme,
    required this.onInsertImage,
    required this.onInsertGif,
    required this.onInsertPdf,
    required this.onInsertLinkPreview,
  });

  final BearThemeData theme;
  final VoidCallback onInsertImage;
  final VoidCallback onInsertGif;
  final VoidCallback onInsertPdf;
  final VoidCallback onInsertLinkPreview;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: const Key("fmt_photo"),
      tooltip: "Insert Photo / File (⇧⌘V)",
      padding: EdgeInsets.zero,
      color: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.cardBorder),
      ),
      onSelected: (value) {
        switch (value) {
          case "image":
            onInsertImage();
          case "gif":
            onInsertGif();
          case "pdf":
            onInsertPdf();
          case "link_preview":
            onInsertLinkPreview();
        }
      },
      itemBuilder: (context) => [
        _row("image", "Insert Photo", "⇧⌘V", Icons.image_outlined),
        _row("gif", "Insert Animated GIF", "", Icons.gif_box_outlined),
        _row("pdf", "Insert PDF Attachment", "", Icons.picture_as_pdf_outlined),
        const PopupMenuDivider(height: 8),
        _row("link_preview", "Insert Link Preview Card", "", Icons.web_outlined),
      ],
      child: SizedBox(
        width: 30,
        height: 30,
        child: Icon(
          Icons.photo_library_outlined,
          size: 17,
          color: theme.formattingBarIcon,
        ),
      ),
    );
  }

  PopupMenuItem<String> _row(String value, String label, String shortcut, IconData icon) {
    return PopupMenuItem<String>(
      value: value,
      height: 32,
      child: Row(
        children: [
          Icon(icon, size: 15, color: theme.secondaryText),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 13, color: theme.bodyText)),
          if (shortcut.isNotEmpty) ...[
            const Spacer(),
            const SizedBox(width: 14),
            Text(shortcut, style: TextStyle(fontSize: 12, color: theme.mutedSyntaxText)),
          ],
        ],
      ),
    );
  }
}

class _OverflowStylesButton extends StatelessWidget {
  const _OverflowStylesButton({
    required this.theme,
    required this.isUnderline,
    required this.isStrike,
    required this.isInlineCode,
    required this.onUnderline,
    required this.onStrikethrough,
    required this.onInlineCode,
    required this.onCodeBlock,
    required this.onHorizontalRule,
    required this.onFootnote,
    required this.onInsertCallout,
    this.onToggleFold,
  });

  final BearThemeData theme;
  final bool isUnderline;
  final bool isStrike;
  final bool isInlineCode;
  final VoidCallback onUnderline;
  final VoidCallback onStrikethrough;
  final VoidCallback onInlineCode;
  final VoidCallback onCodeBlock;
  final VoidCallback onHorizontalRule;
  final VoidCallback onFootnote;
  final ValueChanged<BearCalloutType> onInsertCallout;
  final VoidCallback? onToggleFold;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: const Key("fmt_overflow"),
      tooltip: "More Formatting",
      padding: EdgeInsets.zero,
      color: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.cardBorder),
      ),
      onSelected: (value) {
        if (value.startsWith("callout_")) {
          final name = value.substring("callout_".length);
          for (final type in BearCalloutType.values) {
            if (type.name == name) {
              onInsertCallout(type);
              return;
            }
          }
          return;
        }
        switch (value) {
          case "underline":
            onUnderline();
          case "strike":
            onStrikethrough();
          case "inline_code":
            onInlineCode();
          case "code_block":
            onCodeBlock();
          case "hr":
            onHorizontalRule();
          case "footnote":
            onFootnote();
          case "fold":
            onToggleFold?.call();
        }
      },
      itemBuilder: (context) => [
        _row("underline", "Underline", "⌘U", Icons.format_underlined, active: isUnderline),
        _row("strike", "Strikethrough", "⇧⌘U", Icons.strikethrough_s, active: isStrike),
        _row("inline_code", "Inline Code", "⌥⌘C", Icons.code, active: isInlineCode),
        const PopupMenuDivider(height: 8),
        _row("code_block", "Code Block", "^⌘C", Icons.data_object),
        _row("hr", "Line Separator", "⌥⌘S", Icons.horizontal_rule),
        _row("footnote", "Footnote", "⇧⌘E", Icons.format_list_numbered_rtl),
        if (onToggleFold != null) _row("fold", "Fold / Unfold", "⌘'", Icons.unfold_less),
        const PopupMenuDivider(height: 8),
        for (final type in BearCalloutType.values)
          PopupMenuItem<String>(
            value: "callout_${type.name}",
            height: 30,
            child: Row(
              children: [
                Icon(type.icon, size: 15, color: type.accentColor(theme)),
                const SizedBox(width: 8),
                Text(
                  "${type.label} Callout",
                  style: TextStyle(fontSize: 13, color: theme.bodyText),
                ),
              ],
            ),
          ),
      ],
      child: SizedBox(
        width: 28,
        height: 30,
        child: Icon(Icons.more_vert, size: 17, color: theme.formattingBarIcon),
      ),
    );
  }

  PopupMenuItem<String> _row(
    String value,
    String label,
    String shortcut,
    IconData icon, {
    bool active = false,
  }) {
    return PopupMenuItem<String>(
      value: value,
      height: 32,
      child: Row(
        children: [
          Icon(icon, size: 15, color: active ? theme.accent : theme.secondaryText),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: active ? theme.accent : theme.bodyText,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          const Spacer(),
          const SizedBox(width: 14),
          Text(shortcut, style: TextStyle(fontSize: 12, color: theme.mutedSyntaxText)),
        ],
      ),
    );
  }
}

/// Custom rounded-square checkbox icon matching Bear's Formatting Bar (`S05`).
class _TodoBarGlyph extends StatelessWidget {
  const _TodoBarGlyph({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3.5),
        border: Border.all(color: color, width: 1.4),
      ),
      child: Icon(Icons.check, size: 11, color: color),
    );
  }
}

/// Custom red-bulleted list icon matching Bear's Formatting Bar (`S05`).
class _RedDotListGlyph extends StatelessWidget {
  const _RedDotListGlyph({
    required this.dotColor,
    required this.lineColor,
  });

  final Color dotColor;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 16,
      height: 13,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < 3; i++)
            Row(
              children: [
                Container(
                  width: 3,
                  height: 3,
                  decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Container(height: 1.5, color: lineColor),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Custom highlighter marker icon with Bear-red tip & soft pink stroke (`S05`).
class _HighlighterBarGlyph extends StatelessWidget {
  const _HighlighterBarGlyph({
    required this.strokeColor,
    required this.accentColor,
  });

  final Color strokeColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(20, 18),
      painter: _HighlighterPainter(
        strokeColor: strokeColor,
        accentColor: accentColor,
      ),
    );
  }
}

class _HighlighterPainter extends CustomPainter {
  const _HighlighterPainter({
    required this.strokeColor,
    required this.accentColor,
  });

  final Color strokeColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft pink highlight stroke under the marker tip
    final strokeRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(7, 13, 12, 3.5),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(
      strokeRect,
      Paint()..color = accentColor.withValues(alpha: 0.25),
    );

    // Marker body (angled)
    final body = Path()
      ..moveTo(5, 11)
      ..lineTo(12, 2.5)
      ..lineTo(16.5, 6)
      ..lineTo(9.5, 14.5)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeJoin = StrokeJoin.round,
    );

    // Bear-red chisel tip
    final tip = Path()
      ..moveTo(4.2, 12.2)
      ..lineTo(7.4, 14.8)
      ..lineTo(4.5, 16.2)
      ..lineTo(2.4, 14.5)
      ..close();
    canvas.drawPath(tip, Paint()..color = accentColor);
  }

  @override
  bool shouldRepaint(_HighlighterPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor || oldDelegate.accentColor != accentColor;
}
