import "package:feather/infrastructure/theme/quill_icons.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";

/// An entry in a Quill Snow text dropdown picker (Font, Size, Header).
class QuillPickerOption<T> {
  const QuillPickerOption({
    required this.value,
    required this.label,
    this.previewStyle,
  });

  final T value;
  final String label;
  final TextStyle? previewStyle;
}

/// Quill v2.0.3 Snow text dropdown picker (Font, Size, Header) matching `S05`.
///
/// Renders a fixed-width button with double-chevron (`QuillIconType.dropdown`).
/// When expanded, renders a `1px solid #CCCCCC` top/side border, faded label
/// color, and a `#FFFFFF` bordered overlay menu with live style previews.
class QuillTextPicker<T> extends StatefulWidget {
  const QuillTextPicker({
    super.key,
    required this.value,
    required this.options,
    required this.width,
    required this.onSelected,
    this.tooltip,
  });

  final T value;
  final List<QuillPickerOption<T>> options;
  final double width;
  // ignore: unsafe_variance
  final ValueChanged<T> onSelected;
  final String? tooltip;

  @override
  State<QuillTextPicker<T>> createState() => _QuillTextPickerState<T>();
}

class _QuillTextPickerState<T> extends State<QuillTextPicker<T>> {
  final _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  var _isHovered = false;
  var _isOpen = false;

  @override
  void dispose() {
    _closeOverlay(notify: false);
    super.dispose();
  }

  void _toggle() {
    if (_isOpen) {
      _closeOverlay();
    } else {
      _openOverlay();
    }
  }

  void _openOverlay() {
    if (_overlayEntry != null) {
      return;
    }
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeOverlay,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: const Offset(0, QuillMetrics.toolbarButtonHeight - 1),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: BoxConstraints(minWidth: widget.width),
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  decoration: BoxDecoration(
                    color: QuillColors.toolbarBackground,
                    border: Border.all(color: QuillColors.border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        offset: Offset(0, 2),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: IntrinsicWidth(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final option in widget.options)
                          _QuillTextPickerItem<T>(
                            option: option,
                            isSelected: option.value == widget.value,
                            onTap: () {
                              _closeOverlay();
                              widget.onSelected(option.value);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  void _closeOverlay({bool notify = true}) {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (notify && mounted) {
      setState(() => _isOpen = false);
    } else {
      _isOpen = false;
    }
  }

  String _currentLabel() {
    for (final opt in widget.options) {
      if (opt.value == widget.value) {
        return opt.label;
      }
    }
    return widget.options.first.label;
  }

  @override
  Widget build(BuildContext context) {
    final color = _isOpen
        ? QuillColors.border
        : (_isHovered ? QuillColors.activeBlue : QuillColors.iconDefault);

    final button = CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: Container(
            width: widget.width,
            height: QuillMetrics.toolbarButtonHeight,
            padding: const EdgeInsets.only(left: 5, right: 0),
            decoration: BoxDecoration(
              color: QuillColors.toolbarBackground,
              border: _isOpen
                  ? const Border(
                      top: BorderSide(color: QuillColors.border),
                      left: BorderSide(color: QuillColors.border),
                      right: BorderSide(color: QuillColors.border),
                    )
                  : Border.all(color: Colors.transparent),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _currentLabel(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: QuillTypography.sansSerifFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: color,
                      height: 1.2,
                    ),
                  ),
                ),
                QuillSvgIcon(
                  QuillIconType.dropdown,
                  color: color,
                  size: QuillMetrics.toolbarIconSize,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip, child: button);
    }
    return button;
  }
}

class _QuillTextPickerItem<T> extends StatefulWidget {
  const _QuillTextPickerItem({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final QuillPickerOption<T> option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_QuillTextPickerItem<T>> createState() => _QuillTextPickerItemState<T>();
}

class _QuillTextPickerItemState<T> extends State<_QuillTextPickerItem<T>> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.option.previewStyle ??
        const TextStyle(
          fontFamily: QuillTypography.sansSerifFamily,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        );
    final color = (_hovered || widget.isSelected) ? QuillColors.activeBlue : QuillColors.iconDefault;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(
            widget.option.label,
            style: base.copyWith(color: color),
          ),
        ),
      ),
    );
  }
}

/// Quill v2.0.3 Snow 7x5 (35-swatch) text or background color picker (`S06`).
class QuillColorPicker extends StatefulWidget {
  const QuillColorPicker({
    super.key,
    required this.icon,
    required this.selectedColor,
    required this.onColorSelected,
    this.tooltip,
  });

  final QuillIconType icon;
  final Color? selectedColor;
  final ValueChanged<Color?> onColorSelected;
  final String? tooltip;

  @override
  State<QuillColorPicker> createState() => _QuillColorPickerState();
}

class _QuillColorPickerState extends State<QuillColorPicker> {
  final _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  var _isHovered = false;
  var _isOpen = false;

  @override
  void dispose() {
    _closeOverlay(notify: false);
    super.dispose();
  }

  void _toggle() {
    if (_isOpen) {
      _closeOverlay();
    } else {
      _openOverlay();
    }
  }

  void _openOverlay() {
    if (_overlayEntry != null) {
      return;
    }
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeOverlay,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: const Offset(0, QuillMetrics.toolbarButtonHeight - 1),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 152,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: QuillColors.toolbarBackground,
                    border: Border.all(color: QuillColors.border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        offset: Offset(0, 2),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Wrap(
                    children: [
                      for (var i = 0; i < QuillColors.palette35.length; i++)
                        _QuillColorSwatch(
                          color: QuillColors.palette35[i],
                          isDefaultReset: i == 0 && widget.icon == QuillIconType.color ||
                              i == 7 && widget.icon == QuillIconType.background,
                          isSelected: widget.selectedColor == QuillColors.palette35[i],
                          onTap: () {
                            final picked = QuillColors.palette35[i];
                            final shouldReset = (widget.icon == QuillIconType.color && i == 0) ||
                                (widget.icon == QuillIconType.background && i == 7);
                            _closeOverlay();
                            widget.onColorSelected(shouldReset ? null : picked);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  void _closeOverlay({bool notify = true}) {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (notify && mounted) {
      setState(() => _isOpen = false);
    } else {
      _isOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final iconColor = _isOpen
        ? QuillColors.border
        : (_isHovered ? QuillColors.activeBlue : QuillColors.iconDefault);

    final button = CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: Container(
            width: QuillMetrics.toolbarButtonWidth,
            height: QuillMetrics.toolbarButtonHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: QuillColors.toolbarBackground,
              border: _isOpen
                  ? const Border(
                      top: BorderSide(color: QuillColors.border),
                      left: BorderSide(color: QuillColors.border),
                      right: BorderSide(color: QuillColors.border),
                    )
                  : Border.all(color: Colors.transparent),
            ),
            child: QuillSvgIcon(
              widget.icon,
              color: iconColor,
              colorLabelColor: _isOpen ? null : widget.selectedColor,
              size: QuillMetrics.toolbarIconSize,
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip, child: button);
    }
    return button;
  }
}

class _QuillColorSwatch extends StatefulWidget {
  const _QuillColorSwatch({
    required this.color,
    required this.isDefaultReset,
    required this.isSelected,
    required this.onTap,
  });

  final Color color;
  final bool isDefaultReset;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_QuillColorSwatch> createState() => _QuillColorSwatchState();
}

class _QuillColorSwatchState extends State<_QuillColorSwatch> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final showBorder = _hovered || widget.isSelected || widget.color == const Color(0xFFFFFFFF);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 16,
          height: 16,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: widget.color,
            border: Border.all(
              color: (_hovered || widget.isSelected)
                  ? QuillColors.textPrimary
                  : (showBorder ? const Color(0xFFE0E0E0) : Colors.transparent),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quill v2.0.3 Snow Align icon picker (`S05`: left, center, right, justify).
class QuillAlignPicker extends StatefulWidget {
  const QuillAlignPicker({
    super.key,
    required this.currentAlign,
    required this.onSelected,
  });

  final String currentAlign;
  final ValueChanged<String> onSelected;

  @override
  State<QuillAlignPicker> createState() => _QuillAlignPickerState();
}

class _QuillAlignPickerState extends State<QuillAlignPicker> {
  static const _options = <({String value, QuillIconType icon})>[
    (value: "left", icon: QuillIconType.alignLeft),
    (value: "center", icon: QuillIconType.alignCenter),
    (value: "right", icon: QuillIconType.alignRight),
    (value: "justify", icon: QuillIconType.alignJustify),
  ];

  final _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  var _isHovered = false;
  var _isOpen = false;

  @override
  void dispose() {
    _closeOverlay(notify: false);
    super.dispose();
  }

  QuillIconType _iconFor(String align) {
    return switch (align) {
      "center" => QuillIconType.alignCenter,
      "right" => QuillIconType.alignRight,
      "justify" => QuillIconType.alignJustify,
      _ => QuillIconType.alignLeft,
    };
  }

  void _toggle() {
    if (_isOpen) {
      _closeOverlay();
    } else {
      _openOverlay();
    }
  }

  void _openOverlay() {
    if (_overlayEntry != null) {
      return;
    }
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeOverlay,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: const Offset(0, QuillMetrics.toolbarButtonHeight - 1),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: QuillMetrics.toolbarButtonWidth,
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  decoration: BoxDecoration(
                    color: QuillColors.toolbarBackground,
                    border: Border.all(color: QuillColors.border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        offset: Offset(0, 2),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final opt in _options)
                        _AlignOptionButton(
                          icon: opt.icon,
                          isSelected: widget.currentAlign == opt.value,
                          onTap: () {
                            _closeOverlay();
                            widget.onSelected(opt.value);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    overlay.insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  void _closeOverlay({bool notify = true}) {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (notify && mounted) {
      setState(() => _isOpen = false);
    } else {
      _isOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNonDefault = widget.currentAlign != "left";
    final color = _isOpen
        ? QuillColors.border
        : ((_isHovered || isNonDefault) ? QuillColors.activeBlue : QuillColors.iconDefault);

    return Tooltip(
      message: "Align",
      child: CompositedTransformTarget(
        link: _layerLink,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggle,
            child: Container(
              width: QuillMetrics.toolbarButtonWidth,
              height: QuillMetrics.toolbarButtonHeight,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: QuillColors.toolbarBackground,
                border: _isOpen
                    ? const Border(
                        top: BorderSide(color: QuillColors.border),
                        left: BorderSide(color: QuillColors.border),
                        right: BorderSide(color: QuillColors.border),
                      )
                    : Border.all(color: Colors.transparent),
              ),
              child: QuillSvgIcon(
                _iconFor(widget.currentAlign),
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

class _AlignOptionButton extends StatefulWidget {
  const _AlignOptionButton({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final QuillIconType icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_AlignOptionButton> createState() => _AlignOptionButtonState();
}

class _AlignOptionButtonState extends State<_AlignOptionButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = (_hovered || widget.isSelected) ? QuillColors.activeBlue : QuillColors.iconDefault;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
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
    );
  }
}
