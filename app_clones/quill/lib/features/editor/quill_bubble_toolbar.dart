import "package:feather/infrastructure/editor/quill_selection_state.dart";
import "package:feather/infrastructure/theme/quill_icons.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

/// Authentic Quill v2.0.3 Bubble theme dark floating pill toolbar (`#444444`,
/// `25px` radius, `40px` height, `6px` arrow pointer, `B/I/Link | H1/H2/Quote`
/// in `#CCCCCC` -> `#FFFFFF`, plus inline link entry mode with `×` close, `S14`).
class QuillBubbleToolbar extends StatefulWidget {
  const QuillBubbleToolbar({
    super.key,
    required this.formats,
    required this.isEditingLink,
    this.arrowPointsUp = true,
    required this.onToggleBold,
    required this.onToggleItalic,
    required this.onOpenLinkEditor,
    required this.onSaveLink,
    required this.onCancelLinkEditor,
    required this.onToggleHeader,
    required this.onToggleBlockquote,
  });

  final QuillActiveFormats formats;
  final bool isEditingLink;
  final bool arrowPointsUp;
  final VoidCallback onToggleBold;
  final VoidCallback onToggleItalic;
  final VoidCallback onOpenLinkEditor;
  final ValueChanged<String> onSaveLink;
  final VoidCallback onCancelLinkEditor;
  final ValueChanged<int> onToggleHeader;
  final VoidCallback onToggleBlockquote;

  @override
  State<QuillBubbleToolbar> createState() => _QuillBubbleToolbarState();
}

class _QuillBubbleToolbarState extends State<QuillBubbleToolbar> {
  late final TextEditingController _linkController;
  late final FocusNode _linkFocusNode;

  @override
  void initState() {
    super.initState();
    _linkController = TextEditingController(text: widget.formats.linkUrl ?? "");
    _linkFocusNode = FocusNode();
    if (widget.isEditingLink) {
      _focusLinkInput();
    }
  }

  @override
  void didUpdateWidget(covariant QuillBubbleToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isEditingLink && widget.isEditingLink) {
      _linkController.text = widget.formats.linkUrl ?? "";
      _focusLinkInput();
    }
  }

  void _focusLinkInput() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _linkFocusNode.requestFocus();
        _linkController.selection = TextSelection(baseOffset: 0, extentOffset: _linkController.text.length);
      }
    });
  }

  @override
  void dispose() {
    _linkController.dispose();
    _linkFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final arrow = CustomPaint(
      size: const Size(QuillMetrics.bubbleArrowSize * 2, QuillMetrics.bubbleArrowSize),
      painter: _BubbleArrowPainter(pointsUp: widget.arrowPointsUp),
    );

    final pill = Container(
      height: QuillMetrics.bubblePillHeight,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: QuillColors.bubbleBackground,
        borderRadius: BorderRadius.circular(QuillMetrics.bubblePillRadius),
      ),
      child: widget.isEditingLink ? _buildLinkInputRow() : _buildFormatRow(),
    );

    return Material(
      color: Colors.transparent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: widget.arrowPointsUp ? [arrow, pill] : [pill, arrow],
      ),
    );
  }

  Widget _buildFormatRow() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _BubbleIconButton(
          icon: QuillIconType.bold,
          isActive: widget.formats.isBold,
          onPressed: widget.onToggleBold,
        ),
        _BubbleIconButton(
          icon: QuillIconType.italic,
          isActive: widget.formats.isItalic,
          onPressed: widget.onToggleItalic,
        ),
        _BubbleIconButton(
          icon: QuillIconType.link,
          isActive: widget.formats.linkUrl != null,
          onPressed: widget.onOpenLinkEditor,
        ),
        const SizedBox(width: 14),
        _BubbleIconButton(
          icon: QuillIconType.header,
          isActive: widget.formats.headerLevel == 1,
          onPressed: () => widget.onToggleHeader(1),
        ),
        _BubbleIconButton(
          icon: QuillIconType.header2,
          isActive: widget.formats.headerLevel == 2,
          onPressed: () => widget.onToggleHeader(2),
        ),
        _BubbleIconButton(
          icon: QuillIconType.blockquote,
          isActive: widget.formats.isBlockquote,
          onPressed: widget.onToggleBlockquote,
        ),
      ],
    );
  }

  Widget _buildLinkInputRow() {
    return Focus(
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
          widget.onCancelLinkEditor();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 155,
            child: TextField(
              controller: _linkController,
              focusNode: _linkFocusNode,
              style: const TextStyle(
                fontFamily: QuillTypography.sansSerifFamily,
                fontSize: 13,
                color: QuillColors.bubbleIconActive,
              ),
              cursorColor: QuillColors.bubbleIconActive,
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: "https://quilljs.com",
                hintStyle: TextStyle(
                  fontFamily: QuillTypography.sansSerifFamily,
                  fontSize: 13,
                  color: QuillColors.bubbleIconDefault,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              ),
              onSubmitted: (value) => widget.onSaveLink(value.trim()),
            ),
          ),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onCancelLinkEditor,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Text(
                  "\u00D7",
                  style: TextStyle(
                    fontFamily: QuillTypography.sansSerifFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: QuillColors.bubbleIconDefault,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BubbleIconButton extends StatefulWidget {
  const _BubbleIconButton({
    required this.icon,
    required this.isActive,
    required this.onPressed,
  });

  final QuillIconType icon;
  final bool isActive;
  final VoidCallback onPressed;

  @override
  State<_BubbleIconButton> createState() => _BubbleIconButtonState();
}

class _BubbleIconButtonState extends State<_BubbleIconButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = (widget.isActive || _hovered) ? QuillColors.bubbleIconActive : QuillColors.bubbleIconDefault;
    return MouseRegion(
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
    );
  }
}

class _BubbleArrowPainter extends CustomPainter {
  const _BubbleArrowPainter({required this.pointsUp});

  final bool pointsUp;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = QuillColors.bubbleBackground
      ..style = PaintingStyle.fill;
    final path = Path();
    if (pointsUp) {
      path
        ..moveTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BubbleArrowPainter oldDelegate) => oldDelegate.pointsUp != pointsUp;
}
