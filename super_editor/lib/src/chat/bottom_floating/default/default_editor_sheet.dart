import "dart:ui";

import "package:material_ui/material_ui.dart";
import "package:super_editor/src/chat/bottom_floating/default/default_editor_toolbar.dart";
import "package:super_editor/src/chat/bottom_floating/ui_kit/floating_editor_page_scaffold.dart";
import "package:super_editor/src/chat/bottom_floating/ui_kit/floating_editor_sheet.dart";
import "package:super_editor/src/chat/chat_editor.dart";
import "package:super_editor/src/chat/message_page_scaffold.dart";
import "package:super_editor/src/core/editor.dart";
import "package:super_editor/src/default_editor/document_ime/document_input_ime.dart";

/// A super ellipse sheet, which contains a drag handle, editor, and toolbar.
///
/// This sheet can optionally be composed into a larger sheet, which includes a shadow
/// sheet.
class DefaultFloatingEditorSheet extends StatefulWidget {
  const DefaultFloatingEditorSheet({
    super.key,
    required this.editor,
    required this.messagePageController,
    this.visualEditor,
    this.style = const EditorSheetStyle(),
  });

  final Editor editor;

  final MessagePageController messagePageController;

  final Widget? visualEditor;

  final EditorSheetStyle style;

  @override
  State<DefaultFloatingEditorSheet> createState() => _DefaultFloatingEditorSheetState();
}

class _DefaultFloatingEditorSheetState extends State<DefaultFloatingEditorSheet> {
  final GlobalKey<State<StatefulWidget>> _dragIndicatorKey = GlobalKey();

  final _scrollController = ScrollController();

  final _editorFocusNode = FocusNode();
  late final SoftwareKeyboardController _softwareKeyboardController;

  final ValueNotifier<bool> _hasSelection = ValueNotifier(false);

  var _isUserPressingDown = false;

  @override
  void initState() {
    super.initState();

    _softwareKeyboardController = SoftwareKeyboardController();

    widget.editor.composer.selectionNotifier.addListener(_onSelectionChange);
  }

  @override
  void didUpdateWidget(DefaultFloatingEditorSheet oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.editor != oldWidget.editor) {
      oldWidget.editor.composer.selectionNotifier.removeListener(_onSelectionChange);
      widget.editor.composer.selectionNotifier.addListener(_onSelectionChange);
    }
  }

  @override
  void dispose() {
    widget.editor.composer.selectionNotifier.removeListener(_onSelectionChange);

    _editorFocusNode.dispose();

    _scrollController.dispose();

    super.dispose();
  }

  void _onSelectionChange() {
    _hasSelection.value = widget.editor.composer.selection != null;

    // If the editor doesn't have a selection then when it's collapsed it
    // should be in preview mode. If the editor does have a selection, then
    // when it's collapsed, it should be in intrinsic height mode.
    widget.messagePageController.collapsedMode =
        _hasSelection.value ? MessagePageSheetCollapsedMode.intrinsic : MessagePageSheetCollapsedMode.preview;
  }

  double _dragTouchOffsetFromIndicator = 0;

  void _onVerticalDragStart(DragStartDetails details) {
    _dragTouchOffsetFromIndicator = _dragFingerOffsetFromIndicator(details.globalPosition);

    widget.messagePageController.onDragStart(
      details.globalPosition.dy - _dragIndicatorOffsetFromTop - _dragTouchOffsetFromIndicator,
    );
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    widget.messagePageController.onDragUpdate(
      details.globalPosition.dy - _dragIndicatorOffsetFromTop - _dragTouchOffsetFromIndicator,
    );
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    widget.messagePageController.onDragEnd();
  }

  void _onVerticalDragCancel() {
    widget.messagePageController.onDragEnd();
  }

  double get _dragIndicatorOffsetFromTop {
    final bottomSheetBox = FloatingBottomSheetBoundary.of(context).findRenderObject();
    final dragIndicatorBox = _dragIndicatorKey.currentContext!.findRenderObject()! as RenderBox;

    return dragIndicatorBox.localToGlobal(Offset.zero, ancestor: bottomSheetBox).dy;
  }

  double _dragFingerOffsetFromIndicator(Offset globalDragOffset) {
    final dragIndicatorBox = _dragIndicatorKey.currentContext!.findRenderObject()! as RenderBox;

    return globalDragOffset.dy - dragIndicatorBox.localToGlobal(Offset.zero).dy;
  }

  @override
  Widget build(BuildContext context) {
    return _buildSheet(
      child: _buildSheetContent(),
    );
  }

  Widget _buildSheet({
    required Widget child,
  }) {
    return Listener(
      onPointerDown: (_) => setState(() {
        _isUserPressingDown = true;
      }),
      onPointerUp: (_) => setState(() {
        _isUserPressingDown = false;
      }),
      onPointerCancel: (_) => setState(() {
        _isUserPressingDown = false;
      }),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.all(widget.style.borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4, tileMode: TileMode.decal),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: widget.style.background.withValues(alpha: _isUserPressingDown ? 1.0 : 0.8),
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.all(widget.style.borderRadius),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildSheetContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDragHandle(),
        Flexible(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListenableBuilder(
                listenable: _editorFocusNode,
                builder: (context, child) {
                  if (_editorFocusNode.hasFocus) {
                    return const SizedBox();
                  }

                  return const Padding(
                    padding: EdgeInsets.only(left: 12, bottom: 12),
                    child: AttachmentButton(),
                  );
                },
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: _buildVisualEditor(),
                ),
              ),
              ListenableBuilder(
                listenable: _editorFocusNode,
                builder: (context, child) {
                  if (_editorFocusNode.hasFocus) {
                    return const SizedBox();
                  }

                  return const Padding(
                    padding: EdgeInsets.only(right: 12, bottom: 12),
                    child: DictationButton(),
                  );
                },
              ),
            ],
          ),
        ),
        ListenableBuilder(
          listenable: _editorFocusNode,
          builder: (context, child) {
            if (!_editorFocusNode.hasFocus) {
              return const SizedBox();
            }

            return _buildToolbar();
          },
        )
      ],
    );
  }

  Widget _buildVisualEditor() {
    return BottomSheetEditorHeight(
      previewHeight: 32,
      child: widget.visualEditor ??
          SuperChatEditor(
            key: _editorKey,
            editorFocusNode: _editorFocusNode,
            editor: widget.editor,
            pageController: widget.messagePageController,
            scrollController: _scrollController,
            softwareKeyboardController: _softwareKeyboardController,
          ),
    );
  }

  // FIXME: Keyboard keeps closing without a bunch of global keys. Either
  final GlobalKey<State<StatefulWidget>> _editorKey = GlobalKey();

  Widget _buildDragHandle() {
    return ListenableBuilder(
      listenable: _editorFocusNode,
      builder: (context, child) {
        if (!_editorFocusNode.hasFocus) {
          return const SizedBox(height: 12);
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onVerticalDragStart: _onVerticalDragStart,
              onVerticalDragUpdate: _onVerticalDragUpdate,
              onVerticalDragEnd: _onVerticalDragEnd,
              onVerticalDragCancel: _onVerticalDragCancel,
              behavior: HitTestBehavior.opaque,
              // ^ Opaque to handle tough events in our invisible padding.
              child: Padding(
                padding: const EdgeInsets.all(8),
                // ^ Expand the hit area with invisible padding.
                child: Container(
                  key: _dragIndicatorKey,
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildToolbar() {
    return SuperChatFloatingSheetToolbar(
      editor: widget.editor,
      softwareKeyboardController: _softwareKeyboardController,
      onAttachPressed: () {},
      onSendPressed: () {},
    );
  }
}

class AttachmentButton extends StatelessWidget {
  const AttachmentButton({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey.shade200),
      child: const _IconButton(
        icon: Icons.add,
      ),
    );
  }
}

class DictationButton extends StatelessWidget {
  const DictationButton({super.key});

  @override
  Widget build(BuildContext context) {
    return const _IconButton(icon: Icons.multitrack_audio);
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    // ignore: unused_element_parameter
    this.onPressed,
  });

  final IconData icon;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: SizedBox(
        width: 32,
        height: 32,
        child: Center(
          child: Icon(
            icon,
            size: 20,
            color: Colors.grey,
          ),
        ),
      ),
    );
  }
}
