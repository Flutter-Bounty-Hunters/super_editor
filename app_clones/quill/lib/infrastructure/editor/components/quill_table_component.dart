// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import "package:collection/collection.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Renders Quill v2 fixed-layout tables (`width: 100%`, `1px solid #000000`
/// cell borders, `2px 5px` cell padding, `Tab`/`Shift+Tab`/`ArrowUp`/`ArrowDown`
/// cell navigation, `S13`).
class QuillTableComponentBuilder implements ComponentBuilder {
  const QuillTableComponentBuilder({
    required this.onCellChanged,
    this.onCellFocused,
  });

  final void Function(String tableNodeId, int rowIndex, int columnIndex, String plainText) onCellChanged;
  final VoidCallback? onCellFocused;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! QuillTableNode) {
      return null;
    }
    return QuillTableViewModel(
      nodeId: node.id,
      rows: node.rows,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! QuillTableViewModel) {
      return null;
    }
    return BoxComponent(
      key: componentContext.componentKey,
      child: _QuillEditableTableWidget(
        viewModel: componentViewModel,
        onCellChanged: onCellChanged,
        onCellFocused: onCellFocused,
      ),
    );
  }
}

class QuillTableViewModel extends SingleColumnLayoutComponentViewModel {
  QuillTableViewModel({
    required super.nodeId,
    required this.rows,
    super.padding = const EdgeInsets.symmetric(vertical: 6),
    super.opacity = 1.0,
  }) : super(createdAt: null);

  final List<List<QuillTableCell>> rows;

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return QuillTableViewModel(
      nodeId: nodeId,
      rows: rows,
      padding: padding,
      opacity: opacity,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is QuillTableViewModel &&
          runtimeType == other.runtimeType &&
          const DeepCollectionEquality().equals(rows, other.rows);

  @override
  int get hashCode => super.hashCode ^ const DeepCollectionEquality().hash(rows);
}

class _QuillEditableTableWidget extends StatefulWidget {
  const _QuillEditableTableWidget({
    required this.viewModel,
    required this.onCellChanged,
    this.onCellFocused,
  });

  final QuillTableViewModel viewModel;
  final void Function(String tableNodeId, int rowIndex, int columnIndex, String plainText) onCellChanged;
  final VoidCallback? onCellFocused;

  @override
  State<_QuillEditableTableWidget> createState() => _QuillEditableTableWidgetState();
}

class _QuillEditableTableWidgetState extends State<_QuillEditableTableWidget> {
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, FocusNode> _focusNodes = {};

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    for (final f in _focusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(QuillTableCell cell) {
    final existing = _controllers[cell.id];
    final text = cell.text.toPlainText();
    if (existing == null) {
      return _controllers[cell.id] = TextEditingController(text: text);
    }
    if (existing.text != text) {
      existing.text = text;
    }
    return existing;
  }

  (int, int)? _locateCell(String cellId) {
    final rows = widget.viewModel.rows;
    for (var r = 0; r < rows.length; r++) {
      for (var c = 0; c < rows[r].length; c++) {
        if (rows[r][c].id == cellId) {
          return (r, c);
        }
      }
    }
    return null;
  }

  FocusNode _focusFor(QuillTableCell cell) {
    return _focusNodes.putIfAbsent(
      cell.id,
      () {
        late final FocusNode focusNode;
        return focusNode = FocusNode(
          onKeyEvent: (node, event) {
            if (event is! KeyDownEvent) {
              return KeyEventResult.ignored;
            }
            final coords = _locateCell(cell.id);
            if (coords == null) {
              return KeyEventResult.ignored;
            }
            final (r, c) = coords;
            final rows = widget.viewModel.rows;
            final cols = rows.isEmpty ? 0 : rows.first.length;
            if (event.logicalKey == LogicalKeyboardKey.tab) {
              final isShift = HardwareKeyboard.instance.isShiftPressed;
              final flat = r * cols + c + (isShift ? -1 : 1);
              if (flat >= 0 && flat < rows.length * cols) {
                _focusCell(flat ~/ cols, flat % cols);
                return KeyEventResult.handled;
              }
            } else if (event.logicalKey == LogicalKeyboardKey.arrowDown && r + 1 < rows.length) {
              _focusCell(r + 1, c);
              return KeyEventResult.handled;
            } else if (event.logicalKey == LogicalKeyboardKey.arrowUp && r - 1 >= 0) {
              _focusCell(r - 1, c);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
        )..addListener(() {
            if (focusNode.hasFocus) {
              widget.onCellFocused?.call();
            }
          });
      },
    );
  }

  void _focusCell(int r, int c) {
    final targetCell = widget.viewModel.rows[r][c];
    final focusNode = _focusNodes[targetCell.id];
    focusNode?.requestFocus();
    final controller = _controllers[targetCell.id];
    if (controller != null) {
      controller.selection = TextSelection.collapsed(offset: controller.text.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.viewModel.rows;
    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }
    return Table(
      border: TableBorder.all(color: QuillColors.tableBorder),
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        for (var r = 0; r < rows.length; r++)
          TableRow(
            children: [
              for (var c = 0; c < rows[r].length; c++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _focusCell(r, c),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    child: EditableText(
                      controller: _controllerFor(rows[r][c]),
                      focusNode: _focusFor(rows[r][c]),
                      style: const TextStyle(
                        fontFamily: QuillTypography.sansSerifFamily,
                        fontSize: QuillTypography.bodyFontSize,
                        height: QuillTypography.bodyLineHeight,
                        color: QuillColors.textPrimary,
                      ),
                      cursorColor: QuillColors.textPrimary,
                      backgroundCursorColor: QuillColors.border,
                      selectionColor: const Color(0xFFACCEF7),
                      maxLines: null,
                      onChanged: (val) => widget.onCellChanged(widget.viewModel.nodeId, r, c, val),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
