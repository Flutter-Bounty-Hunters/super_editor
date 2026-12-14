import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";

/// Action identifiers dispatched from the 8-item Google Docs top Menu Bar (`S07`).
enum DocsMenuAction {
  newBlankDocument,
  newTab,
  pageSetup,
  togglePageless,
  printPreview,
  undo,
  redo,
  selectAll,
  findAndReplace,
  toggleLeftSidebar,
  toggleRuler,
  toggleNonPrintingChars,
  toggleLineNumbers,
  toggleHideMenus,
  toggleMinimizeComments,
  modeEditing,
  modeSuggesting,
  modeViewing,
  insertImage,
  insertTable,
  insertCodeBlock,
  insertHorizontalLine,
  insertPageBreak,
  insertSectionBreak,
  insertToc,
  insertFootnote,
  insertHeaderFooter,
  insertCoverImage,
  insertChipPeople,
  insertChipDate,
  insertChipDropdown,
  insertChipFile,
  insertChipVoting,
  insertBlockMeetingNotes,
  insertBlockEmailDraft,
  insertBlockProductRoadmap,
  insertBlockDecisionLog,
  insertLink,
  insertComment,
  formatBold,
  formatItalic,
  formatUnderline,
  formatStrikethrough,
  formatSuperscript,
  formatSubscript,
  formatClearFormatting,
  formatHeading1,
  formatHeading2,
  formatHeading3,
  formatNormalText,
  formatToggleMarkdownMode,
  toolsWordCount,
  toolsToggleMarkdownAutoDetect,
  toolsToolFinder,
  helpShortcuts,
}

/// Top 64px Google Docs Material Design 3 Header Bar (`S01`, `S02`, `S06`, `S07`).
class DocsHeaderBar extends StatefulWidget {
  const DocsHeaderBar({
    super.key,
    required this.title,
    required this.isPageless,
    required this.isStarred,
    required this.isMarkdownMode,
    required this.markdownAutoDetectEnabled,
    required this.showRuler,
    required this.showNonPrintingChars,
    required this.showLineNumbers,
    required this.minimizeComments,
    required this.editingMode,
    required this.commentsSidebarOpen,
    required this.unresolvedCommentCount,
    required this.onTitleChanged,
    required this.onToggleStar,
    required this.onToggleMarkdownMode,
    required this.onToggleCommentsSidebar,
    required this.onOpenShareDialog,
    required this.onMenuAction,
    this.leadingLogoOverride,
  });

  final String title;
  final bool isPageless;
  final bool isStarred;
  final bool isMarkdownMode;
  final bool markdownAutoDetectEnabled;
  final bool showRuler;
  final bool showNonPrintingChars;
  final bool showLineNumbers;
  final bool minimizeComments;
  final DocsEditingMode editingMode;
  final bool commentsSidebarOpen;
  final int unresolvedCommentCount;
  final ValueChanged<String> onTitleChanged;
  final VoidCallback onToggleStar;
  final VoidCallback onToggleMarkdownMode;
  final VoidCallback onToggleCommentsSidebar;
  final VoidCallback onOpenShareDialog;
  final ValueChanged<DocsMenuAction> onMenuAction;
  final Widget? leadingLogoOverride;

  @override
  State<DocsHeaderBar> createState() => _DocsHeaderBarState();
}

class _DocsHeaderBarState extends State<DocsHeaderBar> {
  var _editingTitle = false;
  late TextEditingController _titleController;
  final _titleFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.title);
    _titleFocusNode.addListener(_handleTitleFocus);
  }

  @override
  void didUpdateWidget(covariant DocsHeaderBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title && !_editingTitle) {
      _titleController.text = widget.title;
    }
  }

  void _handleTitleFocus() {
    if (!_titleFocusNode.hasFocus && _editingTitle) {
      _commitTitle();
    }
  }

  void _commitTitle() {
    final trimmed = _titleController.text.trim();
    widget.onTitleChanged(trimmed.isEmpty ? "Untitled document" : trimmed);
    setState(() => _editingTitle = false);
  }

  @override
  void dispose() {
    _titleFocusNode.removeListener(_handleTitleFocus);
    _titleFocusNode.dispose();
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.isPageless
        ? DocsThemeData.headerPagelessBackground
        : DocsThemeData.headerPagedBackground;

    return Container(
      height: DocsThemeData.headerBarHeight,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          // Brand icon (`S02`)
          Tooltip(
            message: "Docs home",
            child: InkWell(
              onTap: () {},
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: widget.leadingLogoOverride ?? const _DocsLogoIcon(),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Title row + 8-item Menu Bar
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Row 1: Editable title + .MD badge + Star/Folder/Cloud
                SizedBox(
                  height: 28,
                  child: Row(
                    children: [
                      Flexible(
                        child: _editingTitle
                            ? ConstrainedBox(
                                constraints: const BoxConstraints(minWidth: 120, maxWidth: 340),
                                child: TextField(
                                  key: const Key("docs_title_field"),
                                  controller: _titleController,
                                  focusNode: _titleFocusNode,
                                  autofocus: true,
                                  onSubmitted: (_) => _commitTitle(),
                                  style: const TextStyle(
                                    fontFamily: DocsThemeData.uiFontFamily,
                                    fontFamilyFallback: DocsThemeData.uiFontFallback,
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w400,
                                    color: DocsThemeData.chromeTitleInk,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                      borderSide: const BorderSide(
                                        color: DocsThemeData.inputFocusBorderBlue,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : InkWell(
                                key: const Key("docs_title_button"),
                                onTap: () => setState(() => _editingTitle = true),
                                borderRadius: BorderRadius.circular(4),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  child: Text(
                                    widget.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: DocsThemeData.uiFontFamily,
                                      fontFamilyFallback: DocsThemeData.uiFontFallback,
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w400,
                                      color: DocsThemeData.chromeTitleInk,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: 4),
                      // Optional `.MD` badge (`S06`)
                      Tooltip(
                        message: widget.isMarkdownMode
                            ? "Markdown document badge active (click to toggle)"
                            : "Enable .MD Markdown badge",
                        child: InkWell(
                          key: const Key("docs_md_badge_toggle"),
                          onTap: widget.onToggleMarkdownMode,
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: widget.isMarkdownMode
                                  ? DocsThemeData.markdownBadgeBg
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(4),
                              border: widget.isMarkdownMode
                                  ? null
                                  : Border.all(color: DocsThemeData.pageSheetBorder),
                            ),
                            child: Text(
                              ".MD",
                              style: TextStyle(
                                fontFamily: DocsThemeData.uiFontFamily,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                                color: widget.isMarkdownMode
                                    ? Colors.white
                                    : DocsThemeData.chromeMutedInk,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _HeaderMicroIconButton(
                        icon: widget.isStarred ? Icons.star : Icons.star_border,
                        color: widget.isStarred ? const Color(0xFFF4B400) : DocsThemeData.chromeInk,
                        tooltip: widget.isStarred ? "Remove star" : "Star",
                        onTap: widget.onToggleStar,
                      ),
                      _HeaderMicroIconButton(
                        icon: Icons.drive_file_move_outlined,
                        color: DocsThemeData.chromeInk,
                        tooltip: "Move",
                        onTap: () {},
                      ),
                      const Tooltip(
                        message: "Saved locally",
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(Icons.cloud_done_outlined, size: 17, color: DocsThemeData.chromeMutedInk),
                        ),
                      ),
                    ],
                  ),
                ),

                // Row 2: 8-item Menu Bar (`S07`)
                SizedBox(
                  height: 24,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _DocsMenuTrigger(
                          label: "File",
                          items: [
                            _menuItem(DocsMenuAction.newBlankDocument, "New blank document", Icons.note_add_outlined),
                            _menuItem(DocsMenuAction.newTab, "New document tab", Icons.tab_outlined),
                            const PopupMenuDivider(height: 8),
                            _menuItem(DocsMenuAction.pageSetup, "Page setup", Icons.article_outlined),
                            _menuItem(
                              DocsMenuAction.togglePageless,
                              widget.isPageless ? "Switch to Pages format" : "Switch to Pageless format",
                              Icons.view_stream_outlined,
                            ),
                            const PopupMenuDivider(height: 8),
                            _menuItem(DocsMenuAction.printPreview, "Print", Icons.print_outlined, shortcut: "⌘P"),
                          ],
                          onSelected: widget.onMenuAction,
                        ),
                        _DocsMenuTrigger(
                          label: "Edit",
                          items: [
                            _menuItem(DocsMenuAction.undo, "Undo", Icons.undo, shortcut: "⌘Z"),
                            _menuItem(DocsMenuAction.redo, "Redo", Icons.redo, shortcut: "⌘⇧Z"),
                            const PopupMenuDivider(height: 8),
                            _menuItem(DocsMenuAction.selectAll, "Select all", Icons.select_all, shortcut: "⌘A"),
                            _menuItem(DocsMenuAction.findAndReplace, "Find and replace", Icons.find_replace, shortcut: "⌘⇧H"),
                          ],
                          onSelected: widget.onMenuAction,
                        ),
                        _DocsMenuTrigger(
                          label: "View",
                          items: [
                            _checkMenuItem(
                              DocsMenuAction.modeEditing,
                              "Mode: Editing",
                              widget.editingMode == DocsEditingMode.editing,
                            ),
                            _checkMenuItem(
                              DocsMenuAction.modeSuggesting,
                              "Mode: Suggesting",
                              widget.editingMode == DocsEditingMode.suggesting,
                            ),
                            _checkMenuItem(
                              DocsMenuAction.modeViewing,
                              "Mode: Viewing",
                              widget.editingMode == DocsEditingMode.viewing,
                            ),
                            const PopupMenuDivider(height: 8),
                            _menuItem(DocsMenuAction.toggleLeftSidebar, "Show document tabs & outline", Icons.view_sidebar_outlined),
                            _checkMenuItem(DocsMenuAction.toggleRuler, "Show ruler", widget.showRuler),
                            _checkMenuItem(
                              DocsMenuAction.toggleNonPrintingChars,
                              "Show non-printing characters",
                              widget.showNonPrintingChars,
                              shortcut: "⌘⇧P",
                            ),
                            _checkMenuItem(
                              DocsMenuAction.toggleLineNumbers,
                              "Show line numbers",
                              widget.showLineNumbers,
                            ),
                            _checkMenuItem(
                              DocsMenuAction.toggleMinimizeComments,
                              "Minimize comments",
                              widget.minimizeComments,
                            ),
                            const PopupMenuDivider(height: 8),
                            _menuItem(DocsMenuAction.toggleHideMenus, "Hide the menus (Full screen)", Icons.fullscreen),
                          ],
                          onSelected: widget.onMenuAction,
                        ),
                        _DocsMenuTrigger(
                          label: "Insert",
                          items: [
                            _menuItem(DocsMenuAction.insertImage, "Image", Icons.image_outlined),
                            _menuItem(DocsMenuAction.insertTable, "Table (3 × 3)", Icons.table_chart_outlined),
                            _menuItem(DocsMenuAction.insertCoverImage, "Cover image (Pageless)", Icons.panorama_outlined),
                            const PopupMenuDivider(height: 8),
                            _menuSectionHeader("Building blocks"),
                            _menuItem(DocsMenuAction.insertBlockMeetingNotes, "Meeting notes", Icons.event_note_outlined),
                            _menuItem(DocsMenuAction.insertBlockEmailDraft, "Email draft", Icons.mail_outline),
                            _menuItem(DocsMenuAction.insertBlockProductRoadmap, "Product roadmap", Icons.view_timeline_outlined),
                            _menuItem(DocsMenuAction.insertBlockDecisionLog, "Decision log", Icons.fact_check_outlined),
                            _menuItem(DocsMenuAction.insertCodeBlock, "Code block", Icons.code),
                            const PopupMenuDivider(height: 8),
                            _menuSectionHeader("Smart chips"),
                            _menuItem(DocsMenuAction.insertChipPeople, "People", Icons.person_outline),
                            _menuItem(DocsMenuAction.insertChipDate, "Date", Icons.calendar_today_outlined),
                            _menuItem(DocsMenuAction.insertChipDropdown, "Dropdown", Icons.arrow_drop_down_circle_outlined),
                            _menuItem(DocsMenuAction.insertChipFile, "File", Icons.description_outlined),
                            _menuItem(DocsMenuAction.insertChipVoting, "Voting chip", Icons.thumb_up_alt_outlined),
                            const PopupMenuDivider(height: 8),
                            // Nov 2026 consolidated submenu label (`S07`)
                            _menuSectionHeader("Page elements"),
                            _menuItem(DocsMenuAction.insertHorizontalLine, "Horizontal line", Icons.horizontal_rule),
                            _menuItem(DocsMenuAction.insertPageBreak, "Page break", Icons.insert_page_break_outlined, shortcut: "⌘↵"),
                            _menuItem(DocsMenuAction.insertSectionBreak, "Section break", Icons.view_agenda_outlined),
                            _menuItem(DocsMenuAction.insertToc, "Table of contents", Icons.format_list_bulleted),
                            _menuItem(DocsMenuAction.insertFootnote, "Footnote", Icons.format_quote_outlined, shortcut: "⌘⌥F"),
                            _menuItem(DocsMenuAction.insertHeaderFooter, "Header & page numbers", Icons.vertical_align_top),
                            const PopupMenuDivider(height: 8),
                            _menuItem(DocsMenuAction.insertLink, "Link", Icons.link, shortcut: "⌘K"),
                            _menuItem(DocsMenuAction.insertComment, "Comment", Icons.add_comment_outlined, shortcut: "⌘⌥M"),
                          ],
                          onSelected: widget.onMenuAction,
                        ),
                        _DocsMenuTrigger(
                          label: "Format",
                          items: [
                            _menuItem(DocsMenuAction.formatBold, "Bold", Icons.format_bold, shortcut: "⌘B"),
                            _menuItem(DocsMenuAction.formatItalic, "Italic", Icons.format_italic, shortcut: "⌘I"),
                            _menuItem(DocsMenuAction.formatUnderline, "Underline", Icons.format_underlined, shortcut: "⌘U"),
                            _menuItem(DocsMenuAction.formatStrikethrough, "Strikethrough", Icons.strikethrough_s, shortcut: "⌘⇧X"),
                            _menuItem(DocsMenuAction.formatSuperscript, "Superscript", Icons.superscript, shortcut: "⌘."),
                            _menuItem(DocsMenuAction.formatSubscript, "Subscript", Icons.subscript, shortcut: "⌘,"),
                            const PopupMenuDivider(height: 8),
                            _menuItem(DocsMenuAction.formatNormalText, "Normal text", Icons.notes, shortcut: "⌘⌥0"),
                            _menuItem(DocsMenuAction.formatHeading1, "Heading 1", Icons.title, shortcut: "⌘⌥1"),
                            _menuItem(DocsMenuAction.formatHeading2, "Heading 2", Icons.title, shortcut: "⌘⌥2"),
                            _menuItem(DocsMenuAction.formatHeading3, "Heading 3", Icons.title, shortcut: "⌘⌥3"),
                            const PopupMenuDivider(height: 8),
                            _menuItem(DocsMenuAction.formatClearFormatting, "Clear formatting", Icons.format_clear, shortcut: "⌘\\"),
                            _checkMenuItem(
                              DocsMenuAction.formatToggleMarkdownMode,
                              "Markdown (.MD) document badge",
                              widget.isMarkdownMode,
                            ),
                          ],
                          onSelected: widget.onMenuAction,
                        ),
                        _DocsMenuTrigger(
                          label: "Tools",
                          items: [
                            _menuItem(DocsMenuAction.toolsWordCount, "Word count", Icons.pin_outlined, shortcut: "⌘⇧C"),
                            _checkMenuItem(
                              DocsMenuAction.toolsToggleMarkdownAutoDetect,
                              "Automatically detect Markdown",
                              widget.markdownAutoDetectEnabled,
                            ),
                            _menuItem(DocsMenuAction.toolsToolFinder, "Search the menus", Icons.search, shortcut: "⌥/"),
                          ],
                          onSelected: widget.onMenuAction,
                        ),
                        _DocsMenuTrigger(
                          label: "Extensions",
                          items: [
                            _menuItem(DocsMenuAction.toolsToolFinder, "Manage extensions (local demo)", Icons.extension_outlined),
                          ],
                          onSelected: widget.onMenuAction,
                        ),
                        _DocsMenuTrigger(
                          label: "Help",
                          items: [
                            _menuItem(DocsMenuAction.toolsToolFinder, "Search the menus", Icons.search, shortcut: "⌥/"),
                            _menuItem(DocsMenuAction.helpShortcuts, "Keyboard shortcuts", Icons.keyboard_outlined, shortcut: "⌘/"),
                          ],
                          onSelected: widget.onMenuAction,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Right action cluster (`S01`, `S02`)
          // Presence avatars (desktop width only)
          if (MediaQuery.sizeOf(context).width >= 1060) ...[
            const SizedBox(
              width: 50,
              height: 28,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    child: _PresenceAvatar(
                      initials: "AC",
                      color: Color(0xFF0F9D58),
                      tooltip: "Alan Cook (viewing)",
                    ),
                  ),
                  Positioned(
                    left: 20,
                    child: _PresenceAvatar(
                      initials: "LR",
                      color: Color(0xFFC5221F),
                      tooltip: "Lauren Roberts (editing)",
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
          ],

          // Version history icon (mock chrome)
          IconButton(
            icon: const Icon(Icons.history, size: 21, color: DocsThemeData.chromeInk),
            tooltip: "Last edit was seconds ago",
            onPressed: () {},
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            padding: EdgeInsets.zero,
          ),

          // Open comment history sidebar toggle (`S05`)
          Tooltip(
            message: "Open comment history",
            child: InkWell(
              key: const Key("docs_comments_sidebar_toggle"),
              onTap: widget.onToggleCommentsSidebar,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: widget.commentsSidebarOpen
                      ? DocsThemeData.toolbarButtonSelected
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.comment_outlined,
                      size: 20,
                      color: widget.commentsSidebarOpen
                          ? DocsThemeData.activeTabIndicatorBlue
                          : DocsThemeData.chromeInk,
                    ),
                    if (widget.unresolvedCommentCount > 0)
                      Positioned(
                        top: 5,
                        right: 5,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: DocsThemeData.primaryBlue,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          if (MediaQuery.sizeOf(context).width >= 960)
            IconButton(
              icon: const Icon(Icons.videocam_outlined, size: 21, color: DocsThemeData.chromeInk),
              tooltip: "Join a call or present this tab",
              onPressed: () {},
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              padding: EdgeInsets.zero,
            ),

          const SizedBox(width: 6),

          // Signature `#C2E7FF` M3 split Share pill (`S02`)
          _DocsShareSplitPill(onTap: widget.onOpenShareDialog),

          const SizedBox(width: 12),

          // User profile avatar
          const Tooltip(
            message: "Amanda Hayes (ahayes@cymbal.com)",
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Color(0xFF1A73E8),
              child: Text(
                "AH",
                style: TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

PopupMenuEntry<DocsMenuAction> _menuItem(
  DocsMenuAction action,
  String label,
  IconData icon, {
  String shortcut = "",
}) {
  return PopupMenuItem<DocsMenuAction>(
    value: action,
    height: 32,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Row(
      children: [
        Icon(icon, size: 16, color: DocsThemeData.chromeInk),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontFamilyFallback: DocsThemeData.uiFontFallback,
              fontSize: 13,
              color: DocsThemeData.chromeTitleInk,
            ),
          ),
        ),
        if (shortcut.isNotEmpty) ...[
          const SizedBox(width: 16),
          Text(
            shortcut,
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontSize: 11.5,
              color: DocsThemeData.chromeMutedInk,
            ),
          ),
        ],
      ],
    ),
  );
}

PopupMenuEntry<DocsMenuAction> _checkMenuItem(
  DocsMenuAction action,
  String label,
  bool checked, {
  String shortcut = "",
}) {
  return PopupMenuItem<DocsMenuAction>(
    value: action,
    height: 32,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Row(
      children: [
        SizedBox(
          width: 16,
          child: checked
              ? const Icon(Icons.check, size: 15, color: DocsThemeData.primaryBlue)
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontFamilyFallback: DocsThemeData.uiFontFallback,
              fontSize: 13,
              color: DocsThemeData.chromeTitleInk,
            ),
          ),
        ),
        if (shortcut.isNotEmpty) ...[
          const SizedBox(width: 16),
          Text(
            shortcut,
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontSize: 11.5,
              color: DocsThemeData.chromeMutedInk,
            ),
          ),
        ],
      ],
    ),
  );
}

PopupMenuEntry<DocsMenuAction> _menuSectionHeader(String label) {
  return PopupMenuItem<DocsMenuAction>(
    enabled: false,
    height: 22,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontFamily: DocsThemeData.uiFontFamily,
        fontSize: 10,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: DocsThemeData.chromeMutedInk,
      ),
    ),
  );
}

class _DocsMenuTrigger extends StatefulWidget {
  const _DocsMenuTrigger({
    required this.label,
    required this.items,
    required this.onSelected,
  });

  final String label;
  final List<PopupMenuEntry<DocsMenuAction>> items;
  final ValueChanged<DocsMenuAction> onSelected;

  @override
  State<_DocsMenuTrigger> createState() => _DocsMenuTriggerState();
}

class _DocsMenuTriggerState extends State<_DocsMenuTrigger> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<DocsMenuAction>(
      tooltip: "",
      offset: const Offset(0, 26),
      color: DocsThemeData.popoverSurface,
      elevation: 6,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: DocsThemeData.pageSheetBorder),
      ),
      onSelected: widget.onSelected,
      itemBuilder: (_) => widget.items,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: _hovered ? DocsThemeData.menuRowHover : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            widget.label,
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontFamilyFallback: DocsThemeData.uiFontFallback,
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              color: DocsThemeData.chromeTitleInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderMicroIconButton extends StatelessWidget {
  const _HeaderMicroIconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 17, color: color),
        ),
      ),
    );
  }
}

class _PresenceAvatar extends StatelessWidget {
  const _PresenceAvatar({
    required this.initials,
    required this.color,
    required this.tooltip,
  });

  final String initials;
  final Color color;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
        alignment: Alignment.center,
        child: Text(
          initials,
          style: const TextStyle(
            fontFamily: DocsThemeData.uiFontFamily,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _DocsShareSplitPill extends StatefulWidget {
  const _DocsShareSplitPill({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_DocsShareSplitPill> createState() => _DocsShareSplitPillState();
}

class _DocsShareSplitPillState extends State<_DocsShareSplitPill> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        key: const Key("docs_share_button"),
        onTap: widget.onTap,
        child: Container(
          height: 38,
          decoration: BoxDecoration(
            color: _hovered ? DocsThemeData.sharePillHover : DocsThemeData.sharePillFill,
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.only(left: 16, right: 10),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 16, color: DocsThemeData.sharePillInk),
              SizedBox(width: 7),
              Text(
                "Share",
                style: TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontFamilyFallback: DocsThemeData.uiFontFallback,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: DocsThemeData.sharePillInk,
                ),
              ),
              SizedBox(width: 8),
              SizedBox(
                height: 18,
                child: VerticalDivider(width: 1, color: Color(0x44002760)),
              ),
              SizedBox(width: 4),
              Icon(Icons.arrow_drop_down, size: 18, color: DocsThemeData.sharePillInk),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom-painted Google Docs folded-corner blue document logo (`#2684FC`).
class _DocsLogoIcon extends StatelessWidget {
  const _DocsLogoIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(26, 32),
      painter: _DocsLogoPainter(),
    );
  }
}

class _DocsLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const fold = 8.0;
    const r = 3.0;

    final bodyPath = Path()
      ..moveTo(r, 0)
      ..lineTo(w - fold, 0)
      ..lineTo(w, fold)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();

    canvas.drawPath(bodyPath, Paint()..color = DocsThemeData.docsBrandBlue);

    // Folded top-right triangle
    final foldPath = Path()
      ..moveTo(w - fold, 0)
      ..lineTo(w, fold)
      ..lineTo(w - fold, fold)
      ..close();
    canvas.drawPath(foldPath, Paint()..color = const Color(0xFF1967D2));

    // White document text lines
    final linePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(Offset(5.5, h * 0.48), Offset(w - 5.5, h * 0.48), linePaint)
      ..drawLine(Offset(5.5, h * 0.62), Offset(w - 5.5, h * 0.62), linePaint)
      ..drawLine(Offset(5.5, h * 0.76), Offset(w - 10.5, h * 0.76), linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
