import "dart:async";

import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

// =============================================================================
// 1. Official 8×10 Text & Highlight Color Swatch Picker (`design_tokens.json`)
// =============================================================================

class DocsColorPickerPopover extends StatelessWidget {
  const DocsColorPickerPopover({
    super.key,
    required this.title,
    required this.selectedColor,
    required this.onSelectColor,
    required this.onClearColor,
    this.clearLabel = "None",
  });

  final String title;
  final Color? selectedColor;
  final ValueChanged<Color> onSelectColor;
  final VoidCallback onClearColor;
  final String clearLabel;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key("docs_color_picker_popover"),
      color: DocsThemeData.popoverSurface,
      elevation: 6,
      shadowColor: const Color(0x33000000),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 244,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: DocsThemeData.pageSheetBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: DocsThemeData.uiFontFamily,
                    fontFamilyFallback: DocsThemeData.uiFontFallback,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: DocsThemeData.chromeMutedInk,
                  ),
                ),
                const Spacer(),
                InkWell(
                  key: const Key("docs_color_picker_clear"),
                  onTap: onClearColor,
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.format_color_reset_outlined, size: 14, color: DocsThemeData.chromeInk),
                        const SizedBox(width: 4),
                        Text(
                          clearLabel,
                          style: const TextStyle(
                            fontFamily: DocsThemeData.uiFontFamily,
                            fontFamilyFallback: DocsThemeData.uiFontFallback,
                            fontSize: 12,
                            color: DocsThemeData.chromeInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final row in DocsThemeData.standardColorPalette) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final color in row)
                    _ColorSwatchTile(
                      key: Key("docs_color_swatch_${color.toARGB32().toRadixString(16).padLeft(8, '0')}"),
                      color: color,
                      isSelected: selectedColor?.toARGB32() == color.toARGB32(),
                      onTap: () => onSelectColor(color),
                    ),
                ],
              ),
              const SizedBox(height: 4),
            ],
          ],
        ),
      ),
    );
  }
}

class _ColorSwatchTile extends StatefulWidget {
  const _ColorSwatchTile({
    super.key,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_ColorSwatchTile> createState() => _ColorSwatchTileState();
}

class _ColorSwatchTileState extends State<_ColorSwatchTile> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isLight = widget.color.computeLuminance() > 0.72;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 19,
          height: 19,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.isSelected
                  ? DocsThemeData.primaryBlue
                  : (_hovered ? DocsThemeData.chromeInk : (isLight ? DocsThemeData.pageSheetBorder : Colors.transparent)),
              width: widget.isSelected ? 2 : 1,
            ),
          ),
          child: widget.isSelected
              ? Icon(
                  Icons.check,
                  size: 12,
                  color: isLight ? DocsThemeData.chromeTitleInk : Colors.white,
                )
              : null,
        ),
      ),
    );
  }
}

// =============================================================================
// 2. Inline `@` Search Menu Popover (`S08`, `C02`)
// =============================================================================

enum DocsAtMenuItemKind {
  person,
  dateChip,
  dropdownChip,
  fileChip,
  votingChip,
  placeholderChip,
  meetingNotes,
  emailDraft,
  productRoadmap,
  decisionLog,
  codeBlock,
  table,
  image,
  horizontalLine,
  pageBreak,
  tableOfContents,
  footnote,
}

@immutable
class DocsAtMenuItem {
  const DocsAtMenuItem({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.kind,
    this.person,
    this.keywords = "",
  });

  final String id;
  final String category;
  final String title;
  final String subtitle;
  final IconData icon;
  final DocsAtMenuItemKind kind;
  final DocsPersonDirectoryEntry? person;
  final String keywords;
}

List<DocsAtMenuItem> buildDefaultAtMenuItems() {
  return <DocsAtMenuItem>[
    for (final p in kDocsTeamDirectory)
      DocsAtMenuItem(
        id: "person_${p.email}",
        category: "PEOPLE",
        title: p.name,
        subtitle: "${p.email} • ${p.role}",
        icon: Icons.person_outline,
        kind: DocsAtMenuItemKind.person,
        person: p,
        keywords: "${p.name} ${p.email} ${p.role} people mention",
      ),
    const DocsAtMenuItem(
      id: "chip_date",
      category: "SMART CHIPS",
      title: "Date",
      subtitle: "Insert today's date or pick a calendar date",
      icon: Icons.calendar_today_outlined,
      kind: DocsAtMenuItemKind.dateChip,
      keywords: "date today tomorrow calendar chip",
    ),
    const DocsAtMenuItem(
      id: "chip_dropdown",
      category: "SMART CHIPS",
      title: "Dropdown",
      subtitle: "Project status or review stage pill",
      icon: Icons.arrow_drop_down_circle_outlined,
      kind: DocsAtMenuItemKind.dropdownChip,
      keywords: "dropdown status pill chip select",
    ),
    const DocsAtMenuItem(
      id: "chip_file",
      category: "SMART CHIPS",
      title: "File",
      subtitle: "Link a Drive doc, deck, or spreadsheet chip",
      icon: Icons.description_outlined,
      kind: DocsAtMenuItemKind.fileChip,
      keywords: "file doc drive attachment chip",
    ),
    const DocsAtMenuItem(
      id: "chip_voting",
      category: "SMART CHIPS",
      title: "Voting chip",
      subtitle: "Interactive inline thumbs-up tally",
      icon: Icons.thumb_up_alt_outlined,
      kind: DocsAtMenuItemKind.votingChip,
      keywords: "vote voting emoji tally chip",
    ),
    const DocsAtMenuItem(
      id: "chip_placeholder",
      category: "SMART CHIPS",
      title: "Placeholder chip",
      subtitle: "Reusable template slot token",
      icon: Icons.label_outline,
      kind: DocsAtMenuItemKind.placeholderChip,
      keywords: "placeholder slot template chip",
    ),
    const DocsAtMenuItem(
      id: "bb_meeting",
      category: "BUILDING BLOCKS",
      title: "Meeting notes",
      subtitle: "Date, attendees, agenda, and action items",
      icon: Icons.event_note_outlined,
      kind: DocsAtMenuItemKind.meetingNotes,
      keywords: "meeting notes agenda building block",
    ),
    const DocsAtMenuItem(
      id: "bb_email",
      category: "BUILDING BLOCKS",
      title: "Email draft",
      subtitle: "Structured To / Cc / Subject / Body table",
      icon: Icons.mail_outline,
      kind: DocsAtMenuItemKind.emailDraft,
      keywords: "email draft gmail building block",
    ),
    const DocsAtMenuItem(
      id: "bb_roadmap",
      category: "BUILDING BLOCKS",
      title: "Product roadmap",
      subtitle: "Project, status dropdown, and milestone table",
      icon: Icons.view_timeline_outlined,
      kind: DocsAtMenuItemKind.productRoadmap,
      keywords: "product roadmap tracker building block",
    ),
    const DocsAtMenuItem(
      id: "bb_decision",
      category: "BUILDING BLOCKS",
      title: "Decision log",
      subtitle: "Detailed decision log with People & Status chips",
      icon: Icons.fact_check_outlined,
      kind: DocsAtMenuItemKind.decisionLog,
      keywords: "decision log table building block",
    ),
    const DocsAtMenuItem(
      id: "bb_code",
      category: "BUILDING BLOCKS",
      title: "Code block",
      subtitle: "Syntax-highlighted snippet card",
      icon: Icons.code,
      kind: DocsAtMenuItemKind.codeBlock,
      keywords: "code block snippet java dart python javascript",
    ),
    const DocsAtMenuItem(
      id: "pe_table",
      category: "PAGE ELEMENTS",
      title: "Table",
      subtitle: "Insert a 3 × 3 editable table",
      icon: Icons.table_chart_outlined,
      kind: DocsAtMenuItemKind.table,
      keywords: "table grid rows columns",
    ),
    const DocsAtMenuItem(
      id: "pe_image",
      category: "PAGE ELEMENTS",
      title: "Image",
      subtitle: "Insert an editable graphic with wrap controls",
      icon: Icons.image_outlined,
      kind: DocsAtMenuItemKind.image,
      keywords: "image photo diagram picture",
    ),
    const DocsAtMenuItem(
      id: "pe_hr",
      category: "PAGE ELEMENTS",
      title: "Horizontal line",
      subtitle: "Insert a section divider",
      icon: Icons.horizontal_rule,
      kind: DocsAtMenuItemKind.horizontalLine,
      keywords: "horizontal line divider rule hr",
    ),
    const DocsAtMenuItem(
      id: "pe_page_break",
      category: "PAGE ELEMENTS",
      title: "Page break",
      subtitle: "Start content on a new page",
      icon: Icons.insert_page_break_outlined,
      kind: DocsAtMenuItemKind.pageBreak,
      keywords: "page break split sheet",
    ),
    const DocsAtMenuItem(
      id: "pe_toc",
      category: "PAGE ELEMENTS",
      title: "Table of contents",
      subtitle: "Auto-generated list of document headings",
      icon: Icons.format_list_bulleted,
      kind: DocsAtMenuItemKind.tableOfContents,
      keywords: "table of contents toc outline headings",
    ),
    const DocsAtMenuItem(
      id: "pe_footnote",
      category: "PAGE ELEMENTS",
      title: "Footnote",
      subtitle: "Add a numbered footnote reference",
      icon: Icons.format_quote_outlined,
      kind: DocsAtMenuItemKind.footnote,
      keywords: "footnote reference citation",
    ),
  ];
}

final List<DocsAtMenuItem> _kDefaultAtMenuItems = buildDefaultAtMenuItems();

/// Returns filtered `@` Search Menu items matching [query] using Google Docs'
/// S08 ordering (top 2 people above Smart Chips when query is empty).
List<DocsAtMenuItem> filterDocsAtMenuItems(String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) {
    // Match Google Docs S08: show top 2 people above SMART CHIPS so chips are visible immediately
    var peopleShown = 0;
    return _kDefaultAtMenuItems.where((item) {
      if (item.kind == DocsAtMenuItemKind.person) {
        peopleShown++;
        return peopleShown <= 2;
      }
      return true;
    }).toList();
  }
  return _kDefaultAtMenuItems.where((item) {
    return item.title.toLowerCase().contains(q) ||
        item.subtitle.toLowerCase().contains(q) ||
        item.category.toLowerCase().contains(q) ||
        item.keywords.toLowerCase().contains(q);
  }).toList();
}

class DocsAtSearchMenuCard extends StatefulWidget {
  const DocsAtSearchMenuCard({
    super.key,
    required this.query,
    required this.onSelectItem,
    required this.onDismiss,
    this.highlightedIndex,
    this.onHighlightedIndexChanged,
    this.showSearchHeader = false,
    this.maxHeight = 332,
  });

  final String query;
  final ValueChanged<DocsAtMenuItem> onSelectItem;
  final VoidCallback onDismiss;
  final int? highlightedIndex;
  final ValueChanged<int>? onHighlightedIndexChanged;
  final bool showSearchHeader;
  final double maxHeight;

  @override
  State<DocsAtSearchMenuCard> createState() => _DocsAtSearchMenuCardState();
}

class _DocsAtSearchMenuCardState extends State<DocsAtSearchMenuCard> {
  late final TextEditingController _filterController;
  var _localSelectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _filterController = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(covariant DocsAtSearchMenuCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query && _filterController.text != widget.query) {
      _filterController.text = widget.query;
      _localSelectedIndex = 0;
    }
  }

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  int get _activeIndex => widget.highlightedIndex ?? _localSelectedIndex;

  void _setActiveIndex(int index) {
    if (widget.onHighlightedIndexChanged != null) {
      widget.onHighlightedIndexChanged!(index);
    } else {
      setState(() => _localSelectedIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveQuery = widget.showSearchHeader ? _filterController.text : widget.query;
    final items = filterDocsAtMenuItems(effectiveQuery);
    final safeIndex = items.isEmpty ? 0 : _activeIndex.clamp(0, items.length - 1);

    // Group items preserving order, with S08 category headers + right chevron `>`
    final rows = <Widget>[];
    String? lastCategory;
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      if (item.category != lastCategory) {
        final isFirstCategory = lastCategory == null;
        lastCategory = item.category;
        rows.add(
          Padding(
            padding: EdgeInsets.fromLTRB(16, isFirstCategory ? 10 : 12, 14, 6),
            child: Row(
              children: [
                Text(
                  item.category,
                  style: const TextStyle(
                    fontFamily: DocsThemeData.uiFontFamily,
                    fontFamilyFallback: DocsThemeData.uiFontFallback,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                    color: DocsThemeData.chromeMutedInk,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, size: 15, color: DocsThemeData.chromeMutedInk),
              ],
            ),
          ),
        );
      }
      final isHighlighted = i == safeIndex;
      rows.add(
        _AtMenuRow(
          item: item,
          isHighlighted: isHighlighted,
          onHover: () => _setActiveIndex(i),
          onTap: () => widget.onSelectItem(item),
        ),
      );
    }

    return Container(
      width: 286,
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      decoration: BoxDecoration(
        color: DocsThemeData.popoverSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DocsThemeData.pageSheetBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showSearchHeader) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 6),
                child: Row(
                  children: [
                    const Icon(Icons.alternate_email, size: 16, color: DocsThemeData.primaryBlue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _filterController,
                        autofocus: false,
                        onChanged: (_) => _setActiveIndex(0),
                        onSubmitted: (_) {
                          if (items.isNotEmpty) {
                            widget.onSelectItem(items[safeIndex]);
                          }
                        },
                        style: const TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontFamilyFallback: DocsThemeData.uiFontFallback,
                          fontSize: 13,
                          color: DocsThemeData.chromeTitleInk,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: "Search menu",
                          hintStyle: TextStyle(fontSize: 12.5, color: DocsThemeData.chromeMutedInk),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 16, color: DocsThemeData.chromeMutedInk),
                      onPressed: widget.onDismiss,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 24, height: 24),
                      tooltip: "Close @ menu",
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: DocsThemeData.pageSheetBorder),
            ],
            Flexible(
              child: items.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(18),
                      child: Text(
                        "No matching people, chips, or blocks",
                        style: TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 12.5,
                          color: DocsThemeData.chromeMutedInk,
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 8),
                      shrinkWrap: true,
                      children: rows,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AtMenuRow extends StatelessWidget {
  const _AtMenuRow({
    required this.item,
    required this.isHighlighted,
    required this.onHover,
    required this.onTap,
  });

  final DocsAtMenuItem item;
  final bool isHighlighted;
  final VoidCallback onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final person = item.person;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHover(),
      child: GestureDetector(
        key: Key("docs_at_item_${item.id}"),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: person != null
              ? const EdgeInsets.symmetric(horizontal: 14, vertical: 5.5)
              : const EdgeInsets.symmetric(horizontal: 16, vertical: 5.5),
          color: isHighlighted ? DocsThemeData.atMenuRowHover : Colors.transparent,
          child: Row(
            children: [
              if (person != null)
                CircleAvatar(
                  radius: 14,
                  backgroundColor: person.avatarColor,
                  child: Text(
                    person.initials,
                    style: const TextStyle(
                      fontFamily: DocsThemeData.uiFontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                )
              else
                SizedBox(
                  width: 22,
                  height: 20,
                  child: Center(
                    child: Icon(item.icon, size: 18, color: DocsThemeData.chromeInk),
                  ),
                ),
              SizedBox(width: person != null ? 12 : 14),
              Expanded(
                child: person != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            person.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: DocsThemeData.uiFontFamily,
                              fontFamilyFallback: DocsThemeData.uiFontFallback,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              color: DocsThemeData.chromeTitleInk,
                              height: 1.25,
                            ),
                          ),
                          Text(
                            person.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: DocsThemeData.uiFontFamily,
                              fontFamilyFallback: DocsThemeData.uiFontFallback,
                              fontSize: 11.5,
                              color: DocsThemeData.chromeMutedInk,
                              height: 1.25,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontFamilyFallback: DocsThemeData.uiFontFallback,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: DocsThemeData.chromeTitleInk,
                          height: 1.25,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 3. Link Insert / Edit Popover (`S12`) & Link Preview Card
// =============================================================================

@immutable
class DocsLinkSuggestion {
  const DocsLinkSuggestion({
    required this.label,
    required this.url,
    required this.icon,
    this.iconColor = DocsThemeData.chromeMutedInk,
    this.subtitle,
  });

  final String label;
  final String url;
  final IconData icon;
  final Color iconColor;
  final String? subtitle;
}

class DocsLinkPopoverCard extends StatefulWidget {
  const DocsLinkPopoverCard({
    super.key,
    required this.initialText,
    required this.initialUrl,
    required this.suggestions,
    required this.onApply,
    required this.onDismiss,
    this.showTextField = false,
    this.maxSuggestionsHeight = 204.0,
  });

  final String initialText;
  final String initialUrl;
  final List<DocsLinkSuggestion> suggestions;
  final void Function(String text, String url) onApply;
  final VoidCallback onDismiss;
  final bool showTextField;
  final double maxSuggestionsHeight;

  @override
  State<DocsLinkPopoverCard> createState() => _DocsLinkPopoverCardState();
}

class _DocsLinkPopoverCardState extends State<DocsLinkPopoverCard> {
  late final TextEditingController _textController;
  late final TextEditingController _urlController;
  late final FocusNode _urlFocusNode;
  var _hoveredIndex = -1;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialText);
    _urlController = TextEditingController(text: widget.initialUrl);
    _urlFocusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _urlFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _urlController.dispose();
    _urlFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final rawUrl = _urlController.text.trim();
    if (rawUrl.isEmpty) {
      return;
    }
    final normalized = rawUrl.startsWith("http://") ||
            rawUrl.startsWith("https://") ||
            rawUrl.startsWith("#") ||
            rawUrl.startsWith("mailto:")
        ? rawUrl
        : "https://$rawUrl";
    final label = _textController.text.trim().isEmpty ? normalized : _textController.text.trim();
    widget.onApply(label, normalized);
  }

  @override
  Widget build(BuildContext context) {
    final query = _urlController.text.trim().toLowerCase();
    final filtered = widget.suggestions.where((t) {
      if (query.isEmpty) {
        return true;
      }
      return t.label.toLowerCase().contains(query) ||
          t.url.toLowerCase().contains(query) ||
          (t.subtitle?.toLowerCase().contains(query) ?? false);
    }).take(6).toList();

    final hasUrl = _urlController.text.trim().isNotEmpty;

    return Focus(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
          widget.onDismiss();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Material(
        color: DocsThemeData.popoverSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: const Color(0x38000000),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 336,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFDADCE0)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.showTextField) ...[
                      _DocsOutlinedField(
                        fieldKey: const Key("docs_link_text_field"),
                        controller: _textController,
                        icon: Icons.short_text,
                        hintText: "Text",
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: 8),
                    ],
                    // Search or paste a link row with `#004BE5` 2px focus outline (`S12`)
                    Row(
                      children: [
                        Expanded(
                          child: _DocsOutlinedField(
                            fieldKey: const Key("docs_link_url_field"),
                            controller: _urlController,
                            focusNode: _urlFocusNode,
                            icon: Icons.search,
                            hintText: "Search or paste a link",
                            autofocus: true,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) => _submit(),
                          ),
                        ),
                        const SizedBox(width: 6),
                        TextButton(
                          key: const Key("docs_link_apply_btn"),
                          onPressed: hasUrl ? _submit : null,
                          style: TextButton.styleFrom(
                            foregroundColor: DocsThemeData.primaryBlue,
                            disabledForegroundColor: const Color(0xFFBDC1C6),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            minimumSize: const Size(52, 34),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          ),
                          child: const Text(
                            "Apply",
                            style: TextStyle(
                              fontFamily: DocsThemeData.uiFontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (filtered.isNotEmpty)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: widget.maxSuggestionsHeight),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < filtered.length; i++)
                          MouseRegion(
                            onEnter: (_) => setState(() => _hoveredIndex = i),
                            onExit: (_) => setState(() {
                              if (_hoveredIndex == i) {
                                _hoveredIndex = -1;
                              }
                            }),
                            child: InkWell(
                              key: Key("docs_link_suggestion_$i"),
                              onTap: () {
                                _urlController.text = filtered[i].url;
                                if (_textController.text.trim().isEmpty) {
                                  _textController.text = filtered[i].label;
                                }
                                _submit();
                              },
                              child: Container(
                                color: _hoveredIndex == i ? const Color(0xFFF1F3F4) : Colors.transparent,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                child: Row(
                                  children: [
                                    Icon(filtered[i].icon, size: 17, color: filtered[i].iconColor),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            filtered[i].label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontFamily: DocsThemeData.uiFontFamily,
                                              fontSize: 13,
                                              color: DocsThemeData.chromeTitleInk,
                                            ),
                                          ),
                                          if (filtered[i].subtitle != null)
                                            Text(
                                              filtered[i].subtitle!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: DocsThemeData.uiFontFamily,
                                                fontSize: 11,
                                                color: DocsThemeData.chromeMutedInk,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const Divider(height: 1, color: Color(0xFFE8EAED)),
              InkWell(
                onTap: () {
                  if (filtered.isNotEmpty) {
                    _urlController.text = filtered.first.url;
                    if (_textController.text.trim().isEmpty) {
                      _textController.text = filtered.first.label;
                    }
                    _submit();
                  }
                },
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Headings and bookmarks",
                          style: TextStyle(
                            fontFamily: DocsThemeData.uiFontFamily,
                            fontSize: 12.5,
                            color: DocsThemeData.chromeTitleInk,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 16, color: DocsThemeData.chromeMutedInk),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocsOutlinedField extends StatelessWidget {
  const _DocsOutlinedField({
    this.fieldKey,
    required this.controller,
    this.focusNode,
    required this.icon,
    required this.hintText,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  final Key? fieldKey;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final IconData icon;
  final String hintText;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      cursorColor: DocsThemeData.bodyTextPrimary,
      cursorWidth: 1.5,
      style: const TextStyle(
        fontFamily: DocsThemeData.uiFontFamily,
        fontSize: 13,
        color: DocsThemeData.chromeTitleInk,
      ),
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: Icon(icon, size: 16, color: DocsThemeData.chromeMutedInk),
        prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 34),
        hintText: hintText,
        hintStyle: const TextStyle(fontSize: 13, color: DocsThemeData.chromeMutedInk),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: Color(0xFFDADCE0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: DocsThemeData.inputFocusBorderBlue, width: 1.8),
        ),
      ),
    );
  }
}

class DocsLinkPreviewCard extends StatefulWidget {
  const DocsLinkPreviewCard({
    super.key,
    required this.url,
    required this.onEdit,
    required this.onRemove,
    required this.onDismiss,
    this.chipTitle,
    this.chipKind = FileChipKind.doc,
    this.onReplaceWithChip,
  });

  final String url;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final VoidCallback onDismiss;
  final String? chipTitle;
  final FileChipKind chipKind;
  final VoidCallback? onReplaceWithChip;

  @override
  State<DocsLinkPreviewCard> createState() => _DocsLinkPreviewCardState();
}

class _DocsLinkPreviewCardState extends State<DocsLinkPreviewCard> {
  var _copied = false;

  (IconData, Color) _iconForKind(FileChipKind kind) {
    return switch (kind) {
      FileChipKind.doc => (Icons.article, const Color(0xFF4285F4)),
      FileChipKind.sheet => (Icons.grid_on, const Color(0xFF0F9D58)),
      FileChipKind.slide => (Icons.slideshow, const Color(0xFFF4B400)),
      FileChipKind.pdf => (Icons.picture_as_pdf, const Color(0xFFEA4335)),
      FileChipKind.figma => (Icons.design_services, const Color(0xFFA259FF)),
      FileChipKind.jira => (Icons.bug_report_outlined, const Color(0xFF2684FF)),
      FileChipKind.confluence => (Icons.auto_stories_outlined, const Color(0xFF0052CC)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (icon, iconColor) = widget.onReplaceWithChip != null
        ? _iconForKind(widget.chipKind)
        : (Icons.public, DocsThemeData.primaryBlue);

    return Material(
      color: DocsThemeData.popoverSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: const Color(0x38000000),
      borderRadius: BorderRadius.circular(8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFDADCE0)),
        ),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 17, color: iconColor),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: Text(
                        widget.url,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 12.5,
                          color: DocsThemeData.linkBlue,
                          decoration: TextDecoration.underline,
                          decorationColor: DocsThemeData.linkBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      key: const Key("docs_link_preview_copy"),
                      icon: Icon(
                        _copied ? Icons.check : Icons.content_copy_outlined,
                        size: 15,
                        color: _copied ? DocsThemeData.suggestingGreen : DocsThemeData.chromeInk,
                      ),
                      tooltip: _copied ? "Copied" : "Copy link",
                      onPressed: () {
                        unawaited(Clipboard.setData(ClipboardData(text: widget.url)));
                        setState(() => _copied = true);
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    ),
                    IconButton(
                      key: const Key("docs_link_preview_edit"),
                      icon: const Icon(Icons.edit_outlined, size: 15, color: DocsThemeData.chromeInk),
                      tooltip: "Edit link",
                      onPressed: widget.onEdit,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    ),
                    IconButton(
                      key: const Key("docs_link_preview_remove"),
                      icon: const Icon(Icons.link_off, size: 15, color: DocsThemeData.chromeInk),
                      tooltip: "Remove link",
                      onPressed: widget.onRemove,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    ),
                  ],
                ),
              ),
              if (widget.onReplaceWithChip != null) ...[
                const Divider(height: 1, color: Color(0xFFE8EAED)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Replace URL with:",
                        style: TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 11.5,
                          color: DocsThemeData.chromeMutedInk,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        key: const Key("docs_link_preview_chip_btn"),
                        onTap: widget.onReplaceWithChip,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: DocsThemeData.smartChipPillBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFDADCE0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 13.5, color: iconColor),
                              const SizedBox(width: 5),
                              Text(
                                widget.chipTitle ?? "Smart chip",
                                style: const TextStyle(
                                  fontFamily: DocsThemeData.uiFontFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: DocsThemeData.chromeTitleInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 4. Find & Replace Floating Bar (`Cmd+F` / `Cmd+Shift+H`)
// =============================================================================

class DocsFindReplaceCard extends StatefulWidget {
  const DocsFindReplaceCard({
    super.key,
    required this.query,
    required this.showReplace,
    required this.matchCase,
    required this.matchCount,
    required this.activeMatchIndex,
    required this.onQueryChanged,
    required this.onToggleReplace,
    required this.onToggleMatchCase,
    required this.onPrevious,
    required this.onNext,
    required this.onReplaceOne,
    required this.onReplaceAll,
    required this.onClose,
  });

  final String query;
  final bool showReplace;
  final bool matchCase;
  final int matchCount;
  final int activeMatchIndex;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onToggleReplace;
  final VoidCallback onToggleMatchCase;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<String> onReplaceOne;
  final ValueChanged<String> onReplaceAll;
  final VoidCallback onClose;

  @override
  State<DocsFindReplaceCard> createState() => _DocsFindReplaceCardState();
}

class _DocsFindReplaceCardState extends State<DocsFindReplaceCard> {
  late final TextEditingController _findController;
  final _replaceController = TextEditingController();
  final _findFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _findController = TextEditingController(text: widget.query);
    HardwareKeyboard.instance.addHandler(_handleGlobalKeyEvent);
  }

  @override
  void didUpdateWidget(DocsFindReplaceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != oldWidget.query && widget.query != _findController.text) {
      _findController.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleGlobalKeyEvent);
    _findController.dispose();
    _replaceController.dispose();
    _findFocusNode.dispose();
    super.dispose();
  }

  bool _handleGlobalKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onClose();
      return true;
    }
    return false;
  }

  KeyEventResult _handleCardKeyEvent(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey != LogicalKeyboardKey.enter ||
        !HardwareKeyboard.instance.isShiftPressed ||
        !_findFocusNode.hasFocus) {
      return KeyEventResult.ignored;
    }
    if (widget.matchCount > 0) {
      widget.onPrevious();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = widget.query.isNotEmpty;
    final counter = !hasQuery
        ? ""
        : widget.matchCount == 0
            ? "0 of 0"
            : "${widget.activeMatchIndex + 1} of ${widget.matchCount}";

    return Focus(
      onKeyEvent: _handleCardKeyEvent,
      child: Material(
        color: DocsThemeData.popoverSurface,
        elevation: 6,
        shadowColor: const Color(0x2E000000),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 382,
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: DocsThemeData.pageSheetBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 34,
                      child: TextField(
                        key: const Key("docs_find_input"),
                        controller: _findController,
                        focusNode: _findFocusNode,
                        autofocus: true,
                        onChanged: widget.onQueryChanged,
                        onSubmitted: (_) {
                          if (widget.matchCount > 0) {
                            widget.onNext();
                          }
                        },
                        style: const TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 13,
                          color: DocsThemeData.chromeInk,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: "Find in document",
                          hintStyle: const TextStyle(
                            fontFamily: DocsThemeData.uiFontFamily,
                            fontSize: 13,
                            color: DocsThemeData.chromeMutedInk,
                          ),
                          suffixIcon: counter.isEmpty
                              ? null
                              : Padding(
                                  padding: const EdgeInsets.only(right: 10, left: 6),
                                  child: Center(
                                    widthFactor: 1,
                                    child: Text(
                                      counter,
                                      key: const Key("docs_find_counter"),
                                      style: TextStyle(
                                        fontFamily: DocsThemeData.uiFontFamily,
                                        fontSize: 11.5,
                                        color: widget.matchCount == 0
                                            ? const Color(0xFFB3261E)
                                            : DocsThemeData.chromeMutedInk,
                                      ),
                                    ),
                                  ),
                                ),
                          suffixIconConstraints: const BoxConstraints(minHeight: 24, minWidth: 0),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: const BorderSide(color: DocsThemeData.pageSheetBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: const BorderSide(color: DocsThemeData.pageSheetBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: const BorderSide(color: DocsThemeData.inputFocusBorderBlue, width: 1.8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 1,
                    height: 20,
                    color: DocsThemeData.pageSheetBorder,
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    key: const Key("docs_find_prev"),
                    icon: const Icon(Icons.keyboard_arrow_up, size: 19),
                    tooltip: "Previous match",
                    onPressed: widget.matchCount > 0 ? widget.onPrevious : null,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                  ),
                  IconButton(
                    key: const Key("docs_find_next"),
                    icon: const Icon(Icons.keyboard_arrow_down, size: 19),
                    tooltip: "Next match",
                    onPressed: widget.matchCount > 0 ? widget.onNext : null,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.showReplace ? DocsThemeData.toolbarButtonSelected : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IconButton(
                      key: const Key("docs_find_toggle_replace"),
                      icon: Icon(
                        Icons.more_vert,
                        size: 17,
                        color: widget.showReplace ? DocsThemeData.primaryBlue : DocsThemeData.chromeInk,
                      ),
                      tooltip: "More options",
                      onPressed: widget.onToggleReplace,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    ),
                  ),
                  IconButton(
                    key: const Key("docs_find_close"),
                    icon: const Icon(Icons.close, size: 17),
                    tooltip: "Close",
                    onPressed: widget.onClose,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                  ),
                ],
              ),
              if (widget.showReplace) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: SizedBox(
                    height: 34,
                    child: TextField(
                      key: const Key("docs_replace_input"),
                      controller: _replaceController,
                      onSubmitted: (_) {
                        if (widget.matchCount > 0) {
                          widget.onReplaceOne(_replaceController.text);
                        }
                      },
                      style: const TextStyle(
                        fontFamily: DocsThemeData.uiFontFamily,
                        fontSize: 13,
                        color: DocsThemeData.chromeInk,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: "Replace with",
                        hintStyle: const TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 13,
                          color: DocsThemeData.chromeMutedInk,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: DocsThemeData.pageSheetBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: DocsThemeData.pageSheetBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: DocsThemeData.inputFocusBorderBlue, width: 1.8),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      InkWell(
                        key: const Key("docs_find_match_case"),
                        onTap: widget.onToggleMatchCase,
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 4, top: 2, bottom: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: Checkbox(
                                  value: widget.matchCase,
                                  onChanged: (_) => widget.onToggleMatchCase(),
                                  activeColor: DocsThemeData.primaryBlue,
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                "Match case",
                                style: TextStyle(
                                  fontFamily: DocsThemeData.uiFontFamily,
                                  fontSize: 12,
                                  color: DocsThemeData.chromeInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton(
                            key: const Key("docs_find_replace_one"),
                            onPressed: widget.matchCount > 0 ? () => widget.onReplaceOne(_replaceController.text) : null,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: DocsThemeData.primaryBlue,
                              side: BorderSide(
                                color: widget.matchCount > 0
                                    ? DocsThemeData.pageSheetBorder
                                    : DocsThemeData.pageSheetBorder.withValues(alpha: 0.5),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            child: const Text(
                              "Replace",
                              style: TextStyle(
                                fontFamily: DocsThemeData.uiFontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          FilledButton(
                            key: const Key("docs_find_replace_all"),
                            onPressed: widget.matchCount > 0 ? () => widget.onReplaceAll(_replaceController.text) : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: DocsThemeData.primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            child: const Text(
                              "Replace all",
                              style: TextStyle(
                                fontFamily: DocsThemeData.uiFontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 5. Tool Finder Command Palette (`Option+/` or Toolbar Magnifier)
// =============================================================================

@immutable
class DocsToolCommand {
  const DocsToolCommand({
    required this.title,
    required this.category,
    required this.shortcut,
    required this.icon,
    required this.action,
  });

  final String title;
  final String category;
  final String shortcut;
  final IconData icon;
  final VoidCallback action;
}

class DocsToolFinderDialog extends StatefulWidget {
  const DocsToolFinderDialog({
    super.key,
    required this.commands,
  });

  final List<DocsToolCommand> commands;

  @override
  State<DocsToolFinderDialog> createState() => _DocsToolFinderDialogState();
}

class _DocsToolFinderDialogState extends State<DocsToolFinderDialog> {
  final _controller = TextEditingController();
  var _selected = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _controller.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.commands
        : widget.commands
            .where((c) => c.title.toLowerCase().contains(q) || c.category.toLowerCase().contains(q))
            .toList();
    final safeIdx = filtered.isEmpty ? 0 : _selected.clamp(0, filtered.length - 1);

    return Dialog(
      backgroundColor: DocsThemeData.popoverSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 18, color: DocsThemeData.primaryBlue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      onChanged: (_) => setState(() => _selected = 0),
                      onSubmitted: (_) {
                        if (filtered.isNotEmpty) {
                          Navigator.of(context).pop();
                          filtered[safeIdx].action();
                        }
                      },
                      style: const TextStyle(fontFamily: DocsThemeData.uiFontFamily, fontSize: 14),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: "Search the menus (Option+/)",
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: DocsThemeData.pageSheetBorder),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final cmd = filtered[index];
                  final selected = index == safeIdx;
                  return InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                      cmd.action();
                    },
                    onHover: (hovering) {
                      if (hovering) {
                        setState(() => _selected = index);
                      }
                    },
                    child: Container(
                      color: selected ? DocsThemeData.atMenuRowHover : Colors.transparent,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      child: Row(
                        children: [
                          Icon(cmd.icon, size: 17, color: DocsThemeData.chromeInk),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cmd.title,
                                  style: const TextStyle(
                                    fontFamily: DocsThemeData.uiFontFamily,
                                    fontSize: 13,
                                    color: DocsThemeData.chromeTitleInk,
                                  ),
                                ),
                                Text(
                                  cmd.category,
                                  style: const TextStyle(
                                    fontFamily: DocsThemeData.uiFontFamily,
                                    fontSize: 11,
                                    color: DocsThemeData.chromeMutedInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (cmd.shortcut.isNotEmpty)
                            Text(
                              cmd.shortcut,
                              style: const TextStyle(
                                fontFamily: DocsThemeData.uiFontFamily,
                                fontSize: 11.5,
                                color: DocsThemeData.chromeMutedInk,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 6. Word Count Dialog (`Cmd+Shift+C`)
// =============================================================================

class DocsWordCountDialog extends StatefulWidget {
  const DocsWordCountDialog({
    super.key,
    required this.pages,
    required this.words,
    required this.characters,
    required this.charactersWithoutSpaces,
    required this.showLiveBadge,
    required this.onToggleLiveBadge,
  });

  final int pages;
  final int words;
  final int characters;
  final int charactersWithoutSpaces;
  final bool showLiveBadge;
  final ValueChanged<bool> onToggleLiveBadge;

  @override
  State<DocsWordCountDialog> createState() => _DocsWordCountDialogState();
}

class _DocsWordCountDialogState extends State<DocsWordCountDialog> {
  late bool _showLive;

  @override
  void initState() {
    super.initState();
    _showLive = widget.showLiveBadge;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: DocsThemeData.popoverSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SizedBox(
        width: 340,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Word count",
                style: TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: DocsThemeData.chromeTitleInk,
                ),
              ),
              const SizedBox(height: 16),
              _WordCountRow(label: "Pages", value: "${widget.pages}"),
              _WordCountRow(label: "Words", value: "${widget.words}"),
              _WordCountRow(label: "Characters", value: "${widget.characters}"),
              _WordCountRow(label: "Characters excluding spaces", value: "${widget.charactersWithoutSpaces}"),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => setState(() => _showLive = !_showLive),
                child: Row(
                  children: [
                    Checkbox(
                      value: _showLive,
                      onChanged: (v) => setState(() => _showLive = v ?? false),
                      visualDensity: VisualDensity.compact,
                    ),
                    const Expanded(
                      child: Text(
                        "Display word count while typing",
                        style: TextStyle(fontFamily: DocsThemeData.uiFontFamily, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("Cancel"),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      widget.onToggleLiveBadge(_showLive);
                      Navigator.of(context).pop();
                    },
                    style: FilledButton.styleFrom(backgroundColor: DocsThemeData.primaryBlue),
                    child: const Text("OK"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WordCountRow extends StatelessWidget {
  const _WordCountRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEAECEF))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: DocsThemeData.uiFontFamily,
                fontSize: 13,
                color: DocsThemeData.chromeInk,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: DocsThemeData.chromeTitleInk,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 7. Page Setup Dialog (`File > Page setup` — Pages vs Pageless)
// =============================================================================

class DocsPageSetupDialog extends StatefulWidget {
  const DocsPageSetupDialog({
    super.key,
    required this.initialSetup,
    required this.onSave,
  });

  final DocsPageSetup initialSetup;
  final ValueChanged<DocsPageSetup> onSave;

  @override
  State<DocsPageSetupDialog> createState() => _DocsPageSetupDialogState();
}

class _DocsPageSetupDialogState extends State<DocsPageSetupDialog> {
  late bool _isPageless;
  late DocsPagelessTextWidth _textWidth;
  late double _marginInches;
  late int _columns;
  late final TextEditingController _watermarkController;

  @override
  void initState() {
    super.initState();
    _isPageless = widget.initialSetup.isPageless;
    _textWidth = widget.initialSetup.pagelessTextWidth;
    _marginInches = widget.initialSetup.marginHorizontalPx / DocsThemeData.pixelsPerInch;
    _columns = widget.initialSetup.columnCount;
    _watermarkController = TextEditingController(text: widget.initialSetup.watermarkText);
  }

  @override
  void dispose() {
    _watermarkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: DocsThemeData.popoverSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SizedBox(
        width: 420,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Page setup",
                style: TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: DocsThemeData.chromeTitleInk,
                ),
              ),
              const SizedBox(height: 14),
              // Pages / Pageless tabs
              Row(
                children: [
                  _SetupTabButton(
                    label: "Pages",
                    selected: !_isPageless,
                    onTap: () => setState(() => _isPageless = false),
                  ),
                  const SizedBox(width: 8),
                  _SetupTabButton(
                    label: "Pageless",
                    selected: _isPageless,
                    onTap: () => setState(() => _isPageless = true),
                  ),
                ],
              ),
              const Divider(height: 1, color: DocsThemeData.pageSheetBorder),
              const SizedBox(height: 14),
              if (_isPageless) ...[
                const Text(
                  "Pageless format removes page breaks, unlocks collapsible headings, and lets you add full-bleed cover images.",
                  style: TextStyle(
                    fontFamily: DocsThemeData.uiFontFamily,
                    fontSize: 12.5,
                    color: DocsThemeData.chromeMutedInk,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  "Text width",
                  style: TextStyle(
                    fontFamily: DocsThemeData.uiFontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: DocsThemeData.chromeInk,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<DocsPagelessTextWidth>(
                  segments: const [
                    ButtonSegment(value: DocsPagelessTextWidth.narrow, label: Text("Narrow")),
                    ButtonSegment(value: DocsPagelessTextWidth.medium, label: Text("Medium")),
                    ButtonSegment(value: DocsPagelessTextWidth.wide, label: Text("Wide")),
                  ],
                  selected: {_textWidth},
                  onSelectionChanged: (set) => setState(() => _textWidth = set.first),
                ),
              ] else ...[
                const Text(
                  'Paper size: Letter (8.5" × 11")',
                  style: TextStyle(
                    fontFamily: DocsThemeData.uiFontFamily,
                    fontSize: 12.5,
                    color: DocsThemeData.chromeInk,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      "Margins:",
                      style: TextStyle(fontFamily: DocsThemeData.uiFontFamily, fontSize: 12.5),
                    ),
                    const SizedBox(width: 12),
                    for (final inches in const [0.5, 0.75, 1.0, 1.25])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text('$inches"'),
                          selected: (_marginInches - inches).abs() < 0.05,
                          onSelected: (_) => setState(() => _marginInches = inches),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      "Columns:",
                      style: TextStyle(fontFamily: DocsThemeData.uiFontFamily, fontSize: 12.5),
                    ),
                    const SizedBox(width: 12),
                    for (final cols in const [1, 2, 3])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text("$cols"),
                          selected: _columns == cols,
                          onSelected: (_) => setState(() => _columns = cols),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _watermarkController,
                  style: const TextStyle(fontFamily: DocsThemeData.uiFontFamily, fontSize: 13),
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: "Watermark text (optional)",
                    hintText: "e.g., CONFIDENTIAL or DRAFT",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("Cancel"),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final marginPx = _marginInches * DocsThemeData.pixelsPerInch;
                      widget.onSave(
                        widget.initialSetup.copyWith(
                          isPageless: _isPageless,
                          pagelessTextWidth: _textWidth,
                          marginHorizontalPx: marginPx,
                          marginVerticalPx: marginPx,
                          columnCount: _columns,
                          watermarkText: _watermarkController.text.trim(),
                        ),
                      );
                      Navigator.of(context).pop();
                    },
                    style: FilledButton.styleFrom(backgroundColor: DocsThemeData.primaryBlue),
                    child: const Text("OK"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SetupTabButton extends StatelessWidget {
  const _SetupTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? DocsThemeData.activeTabIndicatorBlue : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: DocsThemeData.uiFontFamily,
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? DocsThemeData.activeTabIndicatorBlue : DocsThemeData.chromeMutedInk,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 8. Dropdown & Date Smart Chip Pickers (`S09`)
// =============================================================================

/// Anchored Google Docs Dropdown Smart Chip popover card (`S09`).
/// Opens directly beneath the clicked status chip without a dark modal scrim.
class DocsDropdownChipPopover extends StatelessWidget {
  const DocsDropdownChipPopover({
    super.key,
    required this.chip,
    required this.onSelectIndex,
  });

  final DropdownChipPlaceholder chip;
  final ValueChanged<int> onSelectIndex;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key("docs_dropdown_chip_popover"),
      width: 204,
      decoration: BoxDecoration(
        color: DocsThemeData.popoverSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DocsThemeData.pageSheetBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 4, 12, 6),
                child: Text(
                  "Select status",
                  style: TextStyle(
                    fontFamily: DocsThemeData.uiFontFamily,
                    fontFamilyFallback: DocsThemeData.uiFontFallback,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: DocsThemeData.chromeMutedInk,
                  ),
                ),
              ),
              for (int i = 0; i < chip.options.length; i++)
                InkWell(
                  key: Key("docs_dropdown_option_$i"),
                  onTap: () => onSelectIndex(i),
                  hoverColor: DocsThemeData.atMenuRowHover,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: chip.options[i].background,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            chip.options[i].label,
                            style: TextStyle(
                              fontFamily: DocsThemeData.uiFontFamily,
                              fontFamilyFallback: DocsThemeData.uiFontFallback,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: chip.options[i].ink,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (i == chip.selectedIndex)
                          const Icon(Icons.check, size: 15, color: DocsThemeData.primaryBlue),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DocsDropdownChipPickerDialog extends StatelessWidget {
  const DocsDropdownChipPickerDialog({
    super.key,
    required this.chip,
    required this.onSelectIndex,
  });

  final DropdownChipPlaceholder chip;
  final ValueChanged<int> onSelectIndex;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: DocsThemeData.popoverSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: SizedBox(
        width: 260,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Select status",
                style: TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: DocsThemeData.chromeTitleInk,
                ),
              ),
              const SizedBox(height: 10),
              for (int i = 0; i < chip.options.length; i++) ...[
                InkWell(
                  onTap: () {
                    onSelectIndex(i);
                    Navigator.of(context).pop();
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: chip.options[i].background,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            chip.options[i].label,
                            style: TextStyle(
                              fontFamily: DocsThemeData.defaultDocumentFontFamily,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: chip.options[i].ink,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (i == chip.selectedIndex)
                          const Icon(Icons.check, size: 16, color: DocsThemeData.primaryBlue),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class DocsShareDialog extends StatelessWidget {
  const DocsShareDialog({
    super.key,
    required this.documentTitle,
  });

  final String documentTitle;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: DocsThemeData.popoverSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: SizedBox(
        width: 440,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Share "$documentTitle"',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: DocsThemeData.chromeTitleInk,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                "People with access",
                style: TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: DocsThemeData.chromeInk,
                ),
              ),
              const SizedBox(height: 8),
              for (final person in kDocsTeamDirectory.take(4))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: person.avatarColor,
                        child: Text(
                          person.initials,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(person.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                            Text(person.email, style: const TextStyle(fontSize: 11.5, color: DocsThemeData.chromeMutedInk)),
                          ],
                        ),
                      ),
                      Text(
                        person == kDocsTeamDirectory.first ? "Owner" : "Editor",
                        style: const TextStyle(fontSize: 12, color: DocsThemeData.chromeMutedInk),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      unawaited(
                        Clipboard.setData(const ClipboardData(text: "https://docs.google.com/document/d/project-beta-demo")),
                      );
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.link, size: 16),
                    label: const Text("Copy link"),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: FilledButton.styleFrom(backgroundColor: DocsThemeData.primaryBlue),
                    child: const Text("Done"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
