import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

/// Modes supported by the Quill v2.0.3 Snow tooltip (`S07`).
enum QuillSnowTooltipMode {
  linkPreview,
  linkEdit,
  videoEdit,
  formulaEdit,
  imageEdit,
}

/// Authentic Quill v2.0.3 Snow Tooltip (`#FFFFFF`, `1px solid #CCCCCC`,
/// `0 0 5px #DDDDDD` shadow, `5px 12px` padding, `S07`):
/// - Link Preview: `Visit URL: <url>  Edit | Remove`
/// - Edit Modes: `Enter link:` / `Enter video:` / `Enter formula:` / `Enter image:` + input + `Save`
class QuillSnowTooltip extends StatefulWidget {
  const QuillSnowTooltip({
    super.key,
    required this.mode,
    this.initialValue = "",
    this.onSave,
    this.onEditLink,
    this.onRemoveLink,
    this.onVisitLink,
    required this.onDismiss,
  });

  final QuillSnowTooltipMode mode;
  final String initialValue;
  final ValueChanged<String>? onSave;
  final VoidCallback? onEditLink;
  final VoidCallback? onRemoveLink;
  final ValueChanged<String>? onVisitLink;
  final VoidCallback onDismiss;

  @override
  State<QuillSnowTooltip> createState() => _QuillSnowTooltipState();
}

class _QuillSnowTooltipState extends State<QuillSnowTooltip> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _focusNode = FocusNode();
    if (widget.mode != QuillSnowTooltipMode.linkPreview) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNode.requestFocus();
          _controller.selection = TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant QuillSnowTooltip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode || oldWidget.initialValue != widget.initialValue) {
      _controller.text = widget.initialValue;
      if (widget.mode != QuillSnowTooltipMode.linkPreview) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _focusNode.requestFocus();
            _controller.selection = TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _promptLabel {
    return switch (widget.mode) {
      QuillSnowTooltipMode.linkPreview => "Visit URL:",
      QuillSnowTooltipMode.linkEdit => "Enter link:",
      QuillSnowTooltipMode.videoEdit => "Enter video:",
      QuillSnowTooltipMode.formulaEdit => "Enter formula:",
      QuillSnowTooltipMode.imageEdit => "Enter image:",
    };
  }

  String get _placeholder {
    return switch (widget.mode) {
      QuillSnowTooltipMode.linkEdit => "https://quilljs.com",
      QuillSnowTooltipMode.videoEdit => "Embed URL",
      QuillSnowTooltipMode.formulaEdit => "e=mc^2",
      QuillSnowTooltipMode.imageEdit => "https://example.com/image.png",
      QuillSnowTooltipMode.linkPreview => "",
    };
  }

  void _submit() {
    widget.onSave?.call(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
          widget.onDismiss();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: QuillColors.toolbarBackground,
            border: Border.all(color: QuillColors.border),
            boxShadow: const [
              BoxShadow(
                color: QuillColors.tooltipShadow,
                blurRadius: 5,
              ),
            ],
          ),
          child: widget.mode == QuillSnowTooltipMode.linkPreview ? _buildPreviewRow() : _buildEditRow(),
        ),
      ),
    );
  }

  Widget _buildPreviewRow() {
    const labelStyle = TextStyle(
      fontFamily: QuillTypography.sansSerifFamily,
      fontSize: 13,
      color: QuillColors.iconDefault,
    );
    const actionStyle = TextStyle(
      fontFamily: QuillTypography.sansSerifFamily,
      fontSize: 13,
      color: QuillColors.activeBlue,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(_promptLabel, style: labelStyle),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => widget.onVisitLink?.call(widget.initialValue),
              child: Text(
                widget.initialValue,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: actionStyle,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: widget.onEditLink,
            child: const Text("Edit", style: actionStyle),
          ),
        ),
        Container(
          width: 1,
          height: 15,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: QuillColors.border,
        ),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: widget.onRemoveLink,
            child: const Text("Remove", style: actionStyle),
          ),
        ),
      ],
    );
  }

  Widget _buildEditRow() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _promptLabel,
          style: const TextStyle(
            fontFamily: QuillTypography.sansSerifFamily,
            fontSize: 13,
            color: QuillColors.iconDefault,
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 170,
          height: 26,
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            style: const TextStyle(
              fontFamily: QuillTypography.sansSerifFamily,
              fontSize: 13,
              color: QuillColors.textPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: _placeholder,
              hintStyle: const TextStyle(
                fontFamily: QuillTypography.sansSerifFamily,
                fontSize: 13,
                color: QuillColors.placeholder,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
              enabledBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: QuillColors.border),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.zero,
                borderSide: BorderSide(color: QuillColors.activeBlue),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(width: 10),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: _submit,
            child: const Text(
              "Save",
              style: TextStyle(
                fontFamily: QuillTypography.sansSerifFamily,
                fontSize: 13,
                color: QuillColors.activeBlue,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
