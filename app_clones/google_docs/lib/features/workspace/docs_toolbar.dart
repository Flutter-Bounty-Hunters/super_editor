import "dart:async";

import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/infrastructure/editor/overlays/docs_popovers_and_dialogs.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:flutter/material.dart";
import "package:super_editor/super_editor.dart";

/// Snapshot of active formatting at the current selection for live toolbar reflection.
@immutable
class DocsFormattingState {
  const DocsFormattingState({
    this.styleLabel = "Normal text",
    this.fontFamily = DocsThemeData.defaultDocumentFontFamily,
    this.fontSizePt = 11,
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
    this.textColor = DocsThemeData.bodyTextPrimary,
    this.highlightColor,
    this.textAlign = TextAlign.left,
    this.lineSpacing = DocsThemeData.defaultLineHeight,
    this.isChecklist = false,
    this.isUnorderedList = false,
    this.isOrderedList = false,
  });

  final String styleLabel;
  final String fontFamily;
  final int fontSizePt;
  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final bool isStrikethrough;
  final Color textColor;
  final Color? highlightColor;
  final TextAlign textAlign;
  final double lineSpacing;
  final bool isChecklist;
  final bool isUnorderedList;
  final bool isOrderedList;
}

/// Google Docs Material Design 3 pill Formatting Toolbar (`#F3F6FC`, 40px height, 24px radius).
class DocsFormattingToolbar extends StatelessWidget {
  const DocsFormattingToolbar({
    super.key,
    required this.formatting,
    required this.isPageless,
    required this.editingMode,
    required this.zoomPercent,
    required this.menusHidden,
    required this.paintFormatActive,
    required this.onOpenToolFinder,
    required this.onUndo,
    required this.onRedo,
    required this.onPrint,
    required this.onTogglePaintFormat,
    required this.onZoomChanged,
    required this.onApplyBlockStyle,
    required this.onFontFamilyChanged,
    required this.onFontSizeChanged,
    required this.onToggleBold,
    required this.onToggleItalic,
    required this.onToggleUnderline,
    required this.onTextColorChanged,
    required this.onHighlightColorChanged,
    required this.onInsertLink,
    required this.onAddComment,
    required this.onInsertImage,
    required this.onAlignChanged,
    required this.onLineSpacingChanged,
    required this.onToggleChecklist,
    required this.onToggleList,
    required this.onAdjustIndent,
    required this.onClearFormatting,
    required this.onEditingModeChanged,
    required this.onToggleHideMenus,
  });

  final DocsFormattingState formatting;
  final bool isPageless;
  final DocsEditingMode editingMode;
  final int zoomPercent;
  final bool menusHidden;
  final bool paintFormatActive;

  final VoidCallback onOpenToolFinder;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onPrint;
  final VoidCallback onTogglePaintFormat;
  final ValueChanged<int> onZoomChanged;
  final ValueChanged<String> onApplyBlockStyle;
  final ValueChanged<String> onFontFamilyChanged;
  final ValueChanged<int> onFontSizeChanged;
  final VoidCallback onToggleBold;
  final VoidCallback onToggleItalic;
  final VoidCallback onToggleUnderline;
  final ValueChanged<Color?> onTextColorChanged;
  final ValueChanged<Color?> onHighlightColorChanged;
  final VoidCallback onInsertLink;
  final VoidCallback onAddComment;
  final VoidCallback onInsertImage;
  final ValueChanged<TextAlign> onAlignChanged;
  final ValueChanged<double> onLineSpacingChanged;
  final VoidCallback onToggleChecklist;
  final ValueChanged<ListItemType> onToggleList;
  final ValueChanged<bool> onAdjustIndent;
  final VoidCallback onClearFormatting;
  final ValueChanged<DocsEditingMode> onEditingModeChanged;
  final VoidCallback onToggleHideMenus;

  @override
  Widget build(BuildContext context) {
    final outerBg = isPageless
        ? DocsThemeData.headerPagelessBackground
        : DocsThemeData.headerPagedBackground;

    return Container(
      color: outerBg,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Container(
        height: DocsThemeData.toolbarPillHeight,
        decoration: BoxDecoration(
          color: DocsThemeData.toolbarPillSurface,
          borderRadius: BorderRadius.circular(DocsThemeData.toolbarPillRadius),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            // Scrollable left/center tools so no overflow ever occurs on narrower viewports
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Tool Finder (`Option+/`)
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_search"),
                      icon: Icons.search,
                      tooltip: "Search the menus (⌥/)",
                      onTap: onOpenToolFinder,
                    ),
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_undo"),
                      icon: Icons.undo,
                      tooltip: "Undo (⌘Z)",
                      onTap: onUndo,
                    ),
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_redo"),
                      icon: Icons.redo,
                      tooltip: "Redo (⌘⇧Z)",
                      onTap: onRedo,
                    ),
                    _ToolbarIconBtn(
                      icon: Icons.print_outlined,
                      tooltip: "Print (⌘P)",
                      onTap: onPrint,
                    ),
                    _ToolbarIconBtn(
                      icon: Icons.imagesearch_roller_outlined,
                      tooltip: "Paint format",
                      selected: paintFormatActive,
                      onTap: onTogglePaintFormat,
                    ),
                    const _ToolbarDivider(),

                    // Zoom dropdown
                    _ToolbarDropdown(
                      key: const Key("docs_tb_zoom"),
                      label: "$zoomPercent%",
                      width: 68,
                      tooltip: "Zoom",
                      options: [
                        for (final v in const [50, 75, 90, 100, 125, 150, 200])
                          _ToolbarDropdownOption(
                            label: "$v%",
                            isSelected: v == zoomPercent,
                            onSelected: () => onZoomChanged(v),
                          ),
                      ],
                    ),
                    const _ToolbarDivider(),

                    // Paragraph Styles dropdown
                    _ToolbarDropdown(
                      key: const Key("docs_tb_styles"),
                      label: formatting.styleLabel,
                      width: 104,
                      tooltip: "Styles",
                      options: [
                        for (final v in const [
                          "Normal text",
                          "Title",
                          "Subtitle",
                          "Heading 1",
                          "Heading 2",
                          "Heading 3",
                          "Heading 4",
                        ])
                          _ToolbarDropdownOption(
                            label: v,
                            isSelected: v == formatting.styleLabel,
                            height: switch (v) {
                              "Title" => 40,
                              "Heading 1" => 36,
                              _ => 32,
                            },
                            textStyle: switch (v) {
                              "Title" => const TextStyle(
                                  fontFamily: DocsThemeData.defaultDocumentFontFamily,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w400,
                                  color: DocsThemeData.bodyTextPrimary,
                                ),
                              "Subtitle" => const TextStyle(
                                  fontFamily: DocsThemeData.defaultDocumentFontFamily,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w400,
                                  color: DocsThemeData.subtitleInk,
                                ),
                              "Heading 1" => const TextStyle(
                                  fontFamily: DocsThemeData.defaultDocumentFontFamily,
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w400,
                                  color: DocsThemeData.bodyTextPrimary,
                                ),
                              "Heading 2" => const TextStyle(
                                  fontFamily: DocsThemeData.defaultDocumentFontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                  color: DocsThemeData.bodyTextPrimary,
                                ),
                              "Heading 3" => const TextStyle(
                                  fontFamily: DocsThemeData.defaultDocumentFontFamily,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w400,
                                  color: DocsThemeData.heading3Ink,
                                ),
                              "Heading 4" => const TextStyle(
                                  fontFamily: DocsThemeData.defaultDocumentFontFamily,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: DocsThemeData.subtitleInk,
                                ),
                              _ => const TextStyle(
                                  fontFamily: DocsThemeData.defaultDocumentFontFamily,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: DocsThemeData.bodyTextPrimary,
                                ),
                            },
                            onSelected: () => onApplyBlockStyle(v),
                          ),
                      ],
                    ),
                    const _ToolbarDivider(),

                    // Font Family dropdown
                    _ToolbarDropdown(
                      key: const Key("docs_tb_font"),
                      label: formatting.fontFamily,
                      width: 96,
                      tooltip: "Font",
                      options: [
                        for (final v in DocsThemeData.availableDocumentFonts)
                          _ToolbarDropdownOption(
                            label: v,
                            isSelected: v == formatting.fontFamily,
                            textStyle: TextStyle(
                              fontFamily: v,
                              fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: DocsThemeData.chromeTitleInk,
                            ),
                            onSelected: () => onFontFamilyChanged(v),
                          ),
                      ],
                    ),
                    const _ToolbarDivider(),

                    // Font Size stepper (`-` [11] `+`)
                    _FontSizeStepper(
                      fontSizePt: formatting.fontSizePt,
                      onChanged: onFontSizeChanged,
                    ),
                    const _ToolbarDivider(),

                    // Inline character styling: B I U TextColor Highlight
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_bold"),
                      icon: Icons.format_bold,
                      tooltip: "Bold (⌘B)",
                      selected: formatting.isBold,
                      onTap: onToggleBold,
                    ),
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_italic"),
                      icon: Icons.format_italic,
                      tooltip: "Italic (⌘I)",
                      selected: formatting.isItalic,
                      onTap: onToggleItalic,
                    ),
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_underline"),
                      icon: Icons.format_underlined,
                      tooltip: "Underline (⌘U)",
                      selected: formatting.isUnderline,
                      onTap: onToggleUnderline,
                    ),
                    _ToolbarColorPickerButton(
                      key: const Key("docs_tb_text_color"),
                      tooltip: "Text color",
                      icon: Icons.format_color_text,
                      indicatorColor: formatting.textColor,
                      pickerTitle: "Text color",
                      clearLabel: "Reset",
                      onSelectColor: onTextColorChanged,
                      onClearColor: () => onTextColorChanged(null),
                    ),
                    _ToolbarColorPickerButton(
                      key: const Key("docs_tb_highlight_color"),
                      tooltip: "Highlight color",
                      icon: Icons.border_color_outlined,
                      indicatorColor: formatting.highlightColor ?? Colors.transparent,
                      pickerTitle: "Highlight color",
                      clearLabel: "None",
                      onSelectColor: onHighlightColorChanged,
                      onClearColor: () => onHighlightColorChanged(null),
                    ),
                    const _ToolbarDivider(),

                    // Link / Comment / Image
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_link"),
                      icon: Icons.link,
                      tooltip: "Insert link (⌘K)",
                      onTap: onInsertLink,
                    ),
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_comment"),
                      icon: Icons.add_comment_outlined,
                      tooltip: "Add comment (⌘⌥M)",
                      onTap: onAddComment,
                    ),
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_image"),
                      icon: Icons.image_outlined,
                      tooltip: "Insert image",
                      onTap: onInsertImage,
                    ),
                    const _ToolbarDivider(),

                    // Alignment dropdown
                    _AlignmentDropdownButton(
                      currentAlign: formatting.textAlign,
                      onChanged: onAlignChanged,
                    ),

                    // Line & paragraph spacing dropdown
                    _LineSpacingDropdownButton(
                      currentSpacing: formatting.lineSpacing,
                      onChanged: onLineSpacingChanged,
                    ),

                    // Checklist, Bullet, Numbered, Outdent, Indent
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_checklist"),
                      icon: Icons.checklist,
                      tooltip: "Checklist (⌘⇧9)",
                      selected: formatting.isChecklist,
                      onTap: onToggleChecklist,
                    ),
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_bullet_list"),
                      icon: Icons.format_list_bulleted,
                      tooltip: "Bulleted list (⌘⇧8)",
                      selected: formatting.isUnorderedList,
                      onTap: () => onToggleList(ListItemType.unordered),
                    ),
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_numbered_list"),
                      icon: Icons.format_list_numbered,
                      tooltip: "Numbered list (⌘⇧7)",
                      selected: formatting.isOrderedList,
                      onTap: () => onToggleList(ListItemType.ordered),
                    ),
                    _ToolbarIconBtn(
                      icon: Icons.format_indent_decrease,
                      tooltip: "Decrease indent (⌘[)",
                      onTap: () => onAdjustIndent(false),
                    ),
                    _ToolbarIconBtn(
                      icon: Icons.format_indent_increase,
                      tooltip: "Increase indent (⌘])",
                      onTap: () => onAdjustIndent(true),
                    ),
                    _ToolbarIconBtn(
                      key: const Key("docs_tb_clear_format"),
                      icon: Icons.format_clear,
                      tooltip: "Clear formatting (⌘\\)",
                      onTap: onClearFormatting,
                    ),
                  ],
                ),
              ),
            ),

            const _ToolbarDivider(),

            // Right-pinned Editing / Suggesting / Viewing mode switcher (`S05`)
            _EditingModePill(
              mode: editingMode,
              onChanged: onEditingModeChanged,
            ),
            const SizedBox(width: 4),

            // Hide menus chevron (`^` / `v`)
            _ToolbarIconBtn(
              key: const Key("docs_tb_hide_menus"),
              icon: menusHidden ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
              tooltip: menusHidden ? "Show the menus" : "Hide the menus",
              onTap: onToggleHideMenus,
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      color: DocsThemeData.toolbarDivider,
    );
  }
}

class _ToolbarIconBtn extends StatefulWidget {
  const _ToolbarIconBtn({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool selected;

  @override
  State<_ToolbarIconBtn> createState() => _ToolbarIconBtnState();
}

class _ToolbarIconBtnState extends State<_ToolbarIconBtn> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected
        ? DocsThemeData.toolbarButtonSelected
        : (_hovered ? DocsThemeData.toolbarButtonHover : Colors.transparent);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(4),
            ),
            alignment: Alignment.center,
            child: Icon(
              widget.icon,
              size: 17,
              color: widget.selected ? DocsThemeData.activeTabIndicatorBlue : DocsThemeData.chromeInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarDropdownOption {
  const _ToolbarDropdownOption({
    required this.label,
    required this.isSelected,
    required this.onSelected,
    this.textStyle,
    this.height,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;
  final TextStyle? textStyle;
  final double? height;
}

class _ToolbarDropdown extends StatelessWidget {
  const _ToolbarDropdown({
    super.key,
    required this.label,
    required this.width,
    required this.tooltip,
    required this.options,
  });

  final String label;
  final double width;
  final String tooltip;
  final List<_ToolbarDropdownOption> options;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: tooltip,
      offset: const Offset(0, 32),
      color: DocsThemeData.popoverSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: DocsThemeData.pageSheetBorder),
      ),
      onSelected: (index) => options[index].onSelected(),
      itemBuilder: (_) => [
        for (var i = 0; i < options.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: options[i].height ?? 32,
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: options[i].isSelected
                      ? const Icon(Icons.check, size: 15, color: DocsThemeData.primaryBlue)
                      : null,
                ),
                Text(
                  options[i].label,
                  style: options[i].textStyle ??
                      const TextStyle(
                        fontFamily: DocsThemeData.uiFontFamily,
                        fontSize: 13,
                        color: DocsThemeData.chromeTitleInk,
                      ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        width: width,
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontFamilyFallback: DocsThemeData.uiFontFallback,
                  fontSize: 12.5,
                  color: DocsThemeData.chromeTitleInk,
                ),
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 16, color: DocsThemeData.chromeInk),
          ],
        ),
      ),
    );
  }
}

class _FontSizeStepper extends StatelessWidget {
  static const _presetSizes = <int>[8, 9, 10, 11, 12, 14, 16, 18, 20, 24, 30, 36];

  const _FontSizeStepper({
    required this.fontSizePt,
    required this.onChanged,
  });

  final int fontSizePt;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolbarIconBtn(
          key: const Key("docs_tb_size_dec"),
          icon: Icons.remove,
          tooltip: "Decrease font size (⌘⇧,)",
          onTap: () => onChanged((fontSizePt - 1).clamp(6, 96)),
        ),
        PopupMenuButton<int>(
          key: const Key("docs_tb_size_value"),
          tooltip: "Font size",
          offset: const Offset(0, 32),
          color: DocsThemeData.popoverSurface,
          surfaceTintColor: Colors.transparent,
          onSelected: onChanged,
          itemBuilder: (_) => [
            for (final sz in _presetSizes)
              PopupMenuItem<int>(
                value: sz,
                height: 30,
                child: Text(
                  "$sz",
                  style: TextStyle(
                    fontFamily: DocsThemeData.uiFontFamily,
                    fontSize: 13,
                    fontWeight: sz == fontSizePt ? FontWeight.w600 : FontWeight.w400,
                    color: sz == fontSizePt ? DocsThemeData.primaryBlue : DocsThemeData.chromeTitleInk,
                  ),
                ),
              ),
          ],
          child: Container(
            width: 32,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: DocsThemeData.toolbarDivider),
            ),
            child: Text(
              "$fontSizePt",
              style: const TextStyle(
                fontFamily: DocsThemeData.uiFontFamily,
                fontSize: 12.5,
                color: DocsThemeData.chromeTitleInk,
              ),
            ),
          ),
        ),
        _ToolbarIconBtn(
          key: const Key("docs_tb_size_inc"),
          icon: Icons.add,
          tooltip: "Increase font size (⌘⇧.)",
          onTap: () => onChanged((fontSizePt + 1).clamp(6, 96)),
        ),
      ],
    );
  }
}

class _ToolbarColorPickerButton extends StatelessWidget {
  const _ToolbarColorPickerButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.indicatorColor,
    required this.pickerTitle,
    required this.clearLabel,
    required this.onSelectColor,
    required this.onClearColor,
  });

  final String tooltip;
  final IconData icon;
  final Color indicatorColor;
  final String pickerTitle;
  final String clearLabel;
  final ValueChanged<Color> onSelectColor;
  final VoidCallback onClearColor;

  void _openPicker(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) {
      return;
    }
    final offset = box.localToGlobal(Offset(0, box.size.height + 4));

    unawaited(
      showDialog<void>(
        context: context,
        barrierColor: Colors.transparent,
        builder: (dialogContext) {
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => Navigator.of(dialogContext).pop(),
                  behavior: HitTestBehavior.translucent,
                ),
              ),
              Positioned(
                left: offset.dx.clamp(12, MediaQuery.sizeOf(context).width - 260),
                top: offset.dy,
                child: DocsColorPickerPopover(
                  title: pickerTitle,
                  selectedColor: indicatorColor == Colors.transparent ? null : indicatorColor,
                  clearLabel: clearLabel,
                  onSelectColor: (c) {
                    Navigator.of(dialogContext).pop();
                    onSelectColor(c);
                  },
                  onClearColor: () {
                    Navigator.of(dialogContext).pop();
                    onClearColor();
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: () => _openPicker(context),
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 30,
          height: 28,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15.5, color: DocsThemeData.chromeInk),
              const SizedBox(height: 1),
              Container(
                width: 15,
                height: 3,
                decoration: BoxDecoration(
                  color: indicatorColor,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlignmentDropdownButton extends StatelessWidget {
  const _AlignmentDropdownButton({
    required this.currentAlign,
    required this.onChanged,
  });

  final TextAlign currentAlign;
  final ValueChanged<TextAlign> onChanged;

  IconData _iconFor(TextAlign align) => switch (align) {
        TextAlign.center => Icons.format_align_center,
        TextAlign.right => Icons.format_align_right,
        TextAlign.justify => Icons.format_align_justify,
        _ => Icons.format_align_left,
      };

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<TextAlign>(
      tooltip: "Align & indent",
      offset: const Offset(0, 32),
      color: DocsThemeData.popoverSurface,
      surfaceTintColor: Colors.transparent,
      onSelected: onChanged,
      itemBuilder: (_) => const [
        PopupMenuItem(value: TextAlign.left, height: 32, child: Row(children: [Icon(Icons.format_align_left, size: 16), SizedBox(width: 8), Text("Left align")])),
        PopupMenuItem(value: TextAlign.center, height: 32, child: Row(children: [Icon(Icons.format_align_center, size: 16), SizedBox(width: 8), Text("Center align")])),
        PopupMenuItem(value: TextAlign.right, height: 32, child: Row(children: [Icon(Icons.format_align_right, size: 16), SizedBox(width: 8), Text("Right align")])),
        PopupMenuItem(value: TextAlign.justify, height: 32, child: Row(children: [Icon(Icons.format_align_justify, size: 16), SizedBox(width: 8), Text("Justify")])),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_iconFor(currentAlign), size: 17, color: DocsThemeData.chromeInk),
            const Icon(Icons.arrow_drop_down, size: 14, color: DocsThemeData.chromeInk),
          ],
        ),
      ),
    );
  }
}

class _LineSpacingDropdownButton extends StatelessWidget {
  const _LineSpacingDropdownButton({
    required this.currentSpacing,
    required this.onChanged,
  });

  final double currentSpacing;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    const options = <(double, String)>[
      (1.0, "Single (1.0)"),
      (1.15, "1.15"),
      (1.5, "1.5"),
      (2.0, "Double (2.0)"),
    ];
    return PopupMenuButton<double>(
      tooltip: "Line & paragraph spacing",
      offset: const Offset(0, 32),
      color: DocsThemeData.popoverSurface,
      surfaceTintColor: Colors.transparent,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final (val, label) in options)
          PopupMenuItem<double>(
            value: val,
            height: 32,
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: (currentSpacing - val).abs() < 0.05
                      ? const Icon(Icons.check, size: 15, color: DocsThemeData.primaryBlue)
                      : null,
                ),
                Text(label, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
      ],
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Icon(Icons.format_line_spacing, size: 17, color: DocsThemeData.chromeInk),
      ),
    );
  }
}

class _EditingModePill extends StatelessWidget {
  const _EditingModePill({
    required this.mode,
    required this.onChanged,
  });

  final DocsEditingMode mode;
  final ValueChanged<DocsEditingMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final isSuggesting = mode == DocsEditingMode.suggesting;
    final icon = switch (mode) {
      DocsEditingMode.editing => Icons.edit_outlined,
      DocsEditingMode.suggesting => Icons.rate_review_outlined,
      DocsEditingMode.viewing => Icons.visibility_outlined,
    };
    final label = switch (mode) {
      DocsEditingMode.editing => "Editing",
      DocsEditingMode.suggesting => "Suggesting",
      DocsEditingMode.viewing => "Viewing",
    };

    return PopupMenuButton<DocsEditingMode>(
      key: const Key("docs_tb_mode_switcher"),
      tooltip: "Editing mode",
      offset: const Offset(0, 34),
      color: DocsThemeData.popoverSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: DocsThemeData.pageSheetBorder),
      ),
      onSelected: onChanged,
      itemBuilder: (_) => const [
        PopupMenuItem(
          key: Key("docs_mode_item_editing"),
          value: DocsEditingMode.editing,
          child: Row(
            children: [
              Icon(Icons.edit_outlined, size: 17, color: DocsThemeData.chromeInk),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Editing",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      "Edit document directly",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: DocsThemeData.chromeMutedInk),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          key: Key("docs_mode_item_suggesting"),
          value: DocsEditingMode.suggesting,
          child: Row(
            children: [
              Icon(Icons.rate_review_outlined, size: 17, color: DocsThemeData.suggestingGreen),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Suggesting",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      "Edits become green suggestions",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: DocsThemeData.chromeMutedInk),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          key: Key("docs_mode_item_viewing"),
          value: DocsEditingMode.viewing,
          child: Row(
            children: [
              Icon(Icons.visibility_outlined, size: 17, color: DocsThemeData.chromeInk),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Viewing",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      "Read-only view",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: DocsThemeData.chromeMutedInk),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isSuggesting ? DocsThemeData.suggestingModePillBg : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSuggesting ? DocsThemeData.activeTabIndicatorBlue : DocsThemeData.chromeInk,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: DocsThemeData.uiFontFamily,
                fontSize: 12.5,
                fontWeight: isSuggesting ? FontWeight.w600 : FontWeight.w400,
                color: isSuggesting ? DocsThemeData.activeTabIndicatorBlue : DocsThemeData.chromeTitleInk,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.arrow_drop_down,
              size: 16,
              color: isSuggesting ? DocsThemeData.activeTabIndicatorBlue : DocsThemeData.chromeInk,
            ),
          ],
        ),
      ),
    );
  }
}
