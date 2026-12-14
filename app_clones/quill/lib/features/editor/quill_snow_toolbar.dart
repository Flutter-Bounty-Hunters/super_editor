import "package:feather/infrastructure/editor/quill_selection_state.dart";
import "package:feather/infrastructure/overlays/quill_pickers.dart";
import "package:feather/infrastructure/theme/quill_icons.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";

/// Callbacks invoked by the authentic Quill v2.0.3 Snow toolbar.
class QuillToolbarActions {
  const QuillToolbarActions({
    required this.onFontChanged,
    required this.onSizeChanged,
    required this.onHeaderChanged,
    required this.onToggleBold,
    required this.onToggleItalic,
    required this.onToggleUnderline,
    required this.onToggleStrike,
    required this.onTextColorChanged,
    required this.onBackgroundColorChanged,
    required this.onToggleSubscript,
    required this.onToggleSuperscript,
    required this.onToggleBlockquote,
    required this.onToggleCodeBlock,
    required this.onToggleList,
    required this.onChangeIndent,
    required this.onToggleDirection,
    required this.onAlignChanged,
    required this.onRequestLink,
    required this.onRequestImage,
    required this.onRequestVideo,
    required this.onRequestFormula,
    required this.onClean,
  });

  final ValueChanged<String?> onFontChanged;
  final ValueChanged<String?> onSizeChanged;
  final ValueChanged<int?> onHeaderChanged;
  final VoidCallback onToggleBold;
  final VoidCallback onToggleItalic;
  final VoidCallback onToggleUnderline;
  final VoidCallback onToggleStrike;
  final ValueChanged<Color?> onTextColorChanged;
  final ValueChanged<Color?> onBackgroundColorChanged;
  final VoidCallback onToggleSubscript;
  final VoidCallback onToggleSuperscript;
  final VoidCallback onToggleBlockquote;
  final VoidCallback onToggleCodeBlock;
  final ValueChanged<String> onToggleList;
  final ValueChanged<int> onChangeIndent;
  final VoidCallback onToggleDirection;
  final ValueChanged<String> onAlignChanged;
  final VoidCallback onRequestLink;
  final VoidCallback onRequestImage;
  final VoidCallback onRequestVideo;
  final VoidCallback onRequestFormula;
  final VoidCallback onClean;
}

/// Authentic Quill v2.0.3 `.ql-toolbar.ql-snow` rendering exact official
/// `slab/quill@v2.0.3` 18x18 SVG icons, `15px` `ql-formats` group spacing,
/// `#FFFFFF` surface, `1px solid #CCCCCC` border, `#444444` -> `#0066CC` state
/// transitions, and zero invented controls (`S01`, `S03`, `S15`).
class QuillSnowToolbar extends StatelessWidget {
  static const _fontOptions = <QuillPickerOption<String?>>[
    QuillPickerOption(
      value: null,
      label: "Sans Serif",
      previewStyle: TextStyle(fontFamily: QuillTypography.sansSerifFamily, fontSize: 14, fontWeight: FontWeight.w500),
    ),
    QuillPickerOption(
      value: "serif",
      label: "Serif",
      previewStyle: TextStyle(fontFamily: QuillTypography.serifFamily, fontSize: 15, fontWeight: FontWeight.w500),
    ),
    QuillPickerOption(
      value: "monospace",
      label: "Monospace",
      previewStyle: TextStyle(fontFamily: QuillTypography.monospaceFamily, fontSize: 13, fontWeight: FontWeight.w500),
    ),
  ];

  static const _sizeOptions = <QuillPickerOption<String?>>[
    QuillPickerOption(
      value: "small",
      label: "Small",
      previewStyle: TextStyle(fontFamily: QuillTypography.sansSerifFamily, fontSize: 10, fontWeight: FontWeight.w500),
    ),
    QuillPickerOption(
      value: null,
      label: "Normal",
      previewStyle: TextStyle(fontFamily: QuillTypography.sansSerifFamily, fontSize: 14, fontWeight: FontWeight.w500),
    ),
    QuillPickerOption(
      value: "large",
      label: "Large",
      previewStyle: TextStyle(fontFamily: QuillTypography.sansSerifFamily, fontSize: 21, fontWeight: FontWeight.w500),
    ),
    QuillPickerOption(
      value: "huge",
      label: "Huge",
      previewStyle: TextStyle(fontFamily: QuillTypography.sansSerifFamily, fontSize: 35, fontWeight: FontWeight.w500),
    ),
  ];

  static const _compactHeaderOptions = <QuillPickerOption<int?>>[
    QuillPickerOption(
      value: 1,
      label: "Heading 1",
      previewStyle: TextStyle(fontFamily: QuillTypography.sansSerifFamily, fontSize: 24, fontWeight: FontWeight.w700),
    ),
    QuillPickerOption(
      value: 2,
      label: "Heading 2",
      previewStyle: TextStyle(fontFamily: QuillTypography.sansSerifFamily, fontSize: 19, fontWeight: FontWeight.w700),
    ),
    QuillPickerOption(
      value: 3,
      label: "Heading 3",
      previewStyle: TextStyle(fontFamily: QuillTypography.sansSerifFamily, fontSize: 15, fontWeight: FontWeight.w700),
    ),
    QuillPickerOption(
      value: null,
      label: "Normal",
      previewStyle: TextStyle(fontFamily: QuillTypography.sansSerifFamily, fontSize: 14, fontWeight: FontWeight.w500),
    ),
  ];

  const QuillSnowToolbar({
    super.key,
    required this.compact,
    required this.formats,
    required this.actions,
  });

  final bool compact;
  final QuillActiveFormats formats;
  final QuillToolbarActions actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QuillMetrics.toolbarPadding),
      decoration: const BoxDecoration(
        color: QuillColors.toolbarBackground,
        border: Border.fromBorderSide(BorderSide(color: QuillColors.border)),
      ),
      child: Wrap(
        spacing: QuillMetrics.toolbarGroupGap,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: compact ? _buildCompactGroups() : _buildFullGroups(),
      ),
    );
  }

  /// Exact 4-group Quill Snow Default Compact toolbar (`S15`).
  List<Widget> _buildCompactGroups() {
    return [
      _FormatGroup(
        children: [
          QuillTextPicker<int?>(
            value: (formats.headerLevel != null && formats.headerLevel! <= 3) ? formats.headerLevel : null,
            options: _compactHeaderOptions,
            width: QuillMetrics.headerPickerWidth,
            tooltip: "Heading",
            onSelected: actions.onHeaderChanged,
          ),
        ],
      ),
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: QuillIconType.bold,
            isActive: formats.isBold,
            tooltip: "Bold",
            onPressed: actions.onToggleBold,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.italic,
            isActive: formats.isItalic,
            tooltip: "Italic",
            onPressed: actions.onToggleItalic,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.underline,
            isActive: formats.isUnderline,
            tooltip: "Underline",
            onPressed: actions.onToggleUnderline,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.link,
            isActive: formats.linkUrl != null,
            tooltip: "Link",
            onPressed: actions.onRequestLink,
          ),
        ],
      ),
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: QuillIconType.listOrdered,
            isActive: formats.listType == "ordered",
            tooltip: "Ordered List",
            onPressed: () => actions.onToggleList("ordered"),
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.listBullet,
            isActive: formats.listType == "bullet",
            tooltip: "Bullet List",
            onPressed: () => actions.onToggleList("bullet"),
          ),
        ],
      ),
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: QuillIconType.clean,
            isActive: false,
            tooltip: "Remove Formatting",
            onPressed: actions.onClean,
          ),
        ],
      ),
    ];
  }

  /// Exact 9-group Quill Snow Full Standalone toolbar (`S01`, `S03`).
  List<Widget> _buildFullGroups() {
    return [
      // Group 1: Font + Size
      _FormatGroup(
        children: [
          QuillTextPicker<String?>(
            value: formats.font,
            options: _fontOptions,
            width: QuillMetrics.fontPickerWidth,
            tooltip: "Font",
            onSelected: actions.onFontChanged,
          ),
          QuillTextPicker<String?>(
            value: formats.size,
            options: _sizeOptions,
            width: QuillMetrics.sizePickerWidth,
            tooltip: "Size",
            onSelected: actions.onSizeChanged,
          ),
        ],
      ),
      // Group 2: Bold, Italic, Underline, Strike
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: QuillIconType.bold,
            isActive: formats.isBold,
            tooltip: "Bold",
            onPressed: actions.onToggleBold,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.italic,
            isActive: formats.isItalic,
            tooltip: "Italic",
            onPressed: actions.onToggleItalic,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.underline,
            isActive: formats.isUnderline,
            tooltip: "Underline",
            onPressed: actions.onToggleUnderline,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.strike,
            isActive: formats.isStrike,
            tooltip: "Strike",
            onPressed: actions.onToggleStrike,
          ),
        ],
      ),
      // Group 3: Color + Background
      _FormatGroup(
        children: [
          QuillColorPicker(
            icon: QuillIconType.color,
            selectedColor: formats.textColor,
            tooltip: "Text Color",
            onColorSelected: actions.onTextColorChanged,
          ),
          QuillColorPicker(
            icon: QuillIconType.background,
            selectedColor: formats.backgroundColor,
            tooltip: "Background Color",
            onColorSelected: actions.onBackgroundColorChanged,
          ),
        ],
      ),
      // Group 4: Subscript + Superscript
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: QuillIconType.subscript,
            isActive: formats.isSubscript,
            tooltip: "Subscript",
            onPressed: actions.onToggleSubscript,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.superscript,
            isActive: formats.isSuperscript,
            tooltip: "Superscript",
            onPressed: actions.onToggleSuperscript,
          ),
        ],
      ),
      // Group 5: H1, H2, Blockquote, Code Block
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: QuillIconType.header,
            isActive: formats.headerLevel == 1,
            tooltip: "Heading 1",
            onPressed: () => actions.onHeaderChanged(1),
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.header2,
            isActive: formats.headerLevel == 2,
            tooltip: "Heading 2",
            onPressed: () => actions.onHeaderChanged(2),
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.blockquote,
            isActive: formats.isBlockquote,
            tooltip: "Blockquote",
            onPressed: actions.onToggleBlockquote,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.code,
            isActive: formats.isCodeBlock,
            tooltip: "Code Block",
            onPressed: actions.onToggleCodeBlock,
          ),
        ],
      ),
      // Group 6: Ordered, Bullet, Checklist, Outdent, Indent
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: QuillIconType.listOrdered,
            isActive: formats.listType == "ordered",
            tooltip: "Ordered List",
            onPressed: () => actions.onToggleList("ordered"),
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.listBullet,
            isActive: formats.listType == "bullet",
            tooltip: "Bullet List",
            onPressed: () => actions.onToggleList("bullet"),
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.listCheck,
            isActive: formats.listType == "check",
            tooltip: "Checklist",
            onPressed: () => actions.onToggleList("check"),
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.outdent,
            isActive: false,
            tooltip: "Outdent",
            onPressed: () => actions.onChangeIndent(-1),
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.indent,
            isActive: false,
            tooltip: "Indent",
            onPressed: () => actions.onChangeIndent(1),
          ),
        ],
      ),
      // Group 7: Direction + Align
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: formats.isRtl ? QuillIconType.directionRtl : QuillIconType.directionLtr,
            isActive: formats.isRtl,
            tooltip: "Text Direction",
            onPressed: actions.onToggleDirection,
          ),
          QuillAlignPicker(
            currentAlign: formats.align,
            onSelected: actions.onAlignChanged,
          ),
        ],
      ),
      // Group 8: Link, Image, Video, Formula
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: QuillIconType.link,
            isActive: formats.linkUrl != null,
            tooltip: "Link",
            onPressed: actions.onRequestLink,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.image,
            isActive: false,
            tooltip: "Image",
            onPressed: actions.onRequestImage,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.video,
            isActive: false,
            tooltip: "Video",
            onPressed: actions.onRequestVideo,
          ),
          _QuillToolbarIconButton(
            icon: QuillIconType.formula,
            isActive: false,
            tooltip: "Formula",
            onPressed: actions.onRequestFormula,
          ),
        ],
      ),
      // Group 9: Clean
      _FormatGroup(
        children: [
          _QuillToolbarIconButton(
            icon: QuillIconType.clean,
            isActive: false,
            tooltip: "Remove Formatting",
            onPressed: actions.onClean,
          ),
        ],
      ),
    ];
  }
}

class _FormatGroup extends StatelessWidget {
  const _FormatGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}

class _QuillToolbarIconButton extends StatefulWidget {
  const _QuillToolbarIconButton({
    required this.icon,
    required this.isActive,
    required this.tooltip,
    required this.onPressed,
  });

  final QuillIconType icon;
  final bool isActive;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<_QuillToolbarIconButton> createState() => _QuillToolbarIconButtonState();
}

class _QuillToolbarIconButtonState extends State<_QuillToolbarIconButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = (widget.isActive || _hovered) ? QuillColors.activeBlue : QuillColors.iconDefault;
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: SizedBox(
            width: QuillMetrics.toolbarButtonWidth,
            height: QuillMetrics.toolbarButtonHeight,
            child: Center(
              child: QuillSvgIcon(
                widget.icon,
                color: color,
                size: QuillMetrics.toolbarIconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
