import "dart:async";

import "package:bear/editor/bear_attributions.dart";
import "package:bear/editor/bear_rich_nodes.dart";
import "package:bear/theme/bear_theme.dart";
import "package:cupertino_ui/cupertino_ui.dart" show CupertinoIcons;
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Builds Bear 3.0.7's editable Markdown Table component (`S08`, `S18`):
/// - `6 px` rounded border (`#DFDFE2`), shaded bold header (`#F3F5F7`), alternating body fill
/// - Per-column Left / Center / Right alignment
/// - Click any cell to edit inline (`Tab` / `Shift+Tab` moves cells)
/// - Hover/focus cell `⋮` menu: Add/Delete Row & Column, Align Column, Copy Markdown/CSV
class BearTableComponentBuilder implements ComponentBuilder {
  const BearTableComponentBuilder({
    required this.editor,
    required this.theme,
  });

  final Editor editor;
  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! BearTableNode) {
      return null;
    }

    return BearTableComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      tableNode: node,
      selectionColor: const Color(0x00000000),
      caretColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! BearTableComponentViewModel) {
      return null;
    }

    return _BearTableComponent(
      componentKey: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
    );
  }
}

class BearTableComponentViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  BearTableComponentViewModel({
    required super.nodeId,
    required this.tableNode,
    super.createdAt,
    super.maxWidth,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
    DocumentNodeSelection? selection,
    Color selectionColor = Colors.transparent,
    required this.caretColor,
  }) {
    super.selection = selection;
    super.selectionColor = selectionColor;
  }

  final BearTableNode tableNode;
  final Color caretColor;

  @override
  BearTableComponentViewModel copy() {
    return BearTableComponentViewModel(
      nodeId: nodeId,
      tableNode: tableNode,
      createdAt: createdAt,
      maxWidth: maxWidth,
      padding: padding,
      opacity: opacity,
      selection: selection,
      selectionColor: selectionColor,
      caretColor: caretColor,
    );
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other && other is BearTableComponentViewModel && tableNode == other.tableNode;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, tableNode);
}

class _BearTableComponent extends StatefulWidget {
  const _BearTableComponent({
    required this.componentKey,
    required this.viewModel,
    required this.editor,
    required this.theme,
  });

  final GlobalKey componentKey;
  final BearTableComponentViewModel viewModel;
  final Editor editor;
  final BearThemeData theme;

  @override
  State<_BearTableComponent> createState() => _BearTableComponentState();
}

class _BearTableComponentState extends State<_BearTableComponent> {
  (int, int)? _editingCell;
  (int, int)? _hoveredCell;
  TextEditingController? _cellController;
  FocusNode? _cellFocusNode;

  @override
  void dispose() {
    _cellController?.dispose();
    _cellFocusNode?.dispose();
    super.dispose();
  }

  void _updateTable(BearTableNode next) {
    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: widget.viewModel.nodeId,
        newNode: next,
      ),
    ]);
  }

  void _startEditing(int row, int col) {
    _commitCurrentCell();
    final table = widget.viewModel.tableNode;
    if (row >= table.rowCount || col >= table.columnCount) {
      return;
    }

    _cellController?.dispose();
    _cellFocusNode?.dispose();
    final controller = TextEditingController(text: table.rows[row][col].toPlainText());
    final focusNode = FocusNode();
    focusNode.addListener(() {
      if (!focusNode.hasFocus && _editingCell == (row, col) && mounted) {
        _commitCurrentCell();
        setState(() => _editingCell = null);
      }
    });

    setState(() {
      _editingCell = (row, col);
      _cellController = controller;
      _cellFocusNode = focusNode;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _cellFocusNode == focusNode) {
        focusNode.requestFocus();
        controller.selection = TextSelection.collapsed(offset: controller.text.length);
      }
    });
  }

  void _commitCurrentCell() {
    final editing = _editingCell;
    final controller = _cellController;
    if (editing == null || controller == null) {
      return;
    }
    final (row, col) = editing;
    final table = widget.viewModel.tableNode;
    if (row < table.rowCount && col < table.columnCount) {
      final existing = table.rows[row][col];
      if (existing.toPlainText() != controller.text) {
        _updateTable(table.withCellText(row, col, AttributedText(controller.text)));
      }
    }
  }

  void _moveCell(int delta) {
    final editing = _editingCell;
    if (editing == null) {
      return;
    }
    final table = widget.viewModel.tableNode;
    final total = table.rowCount * table.columnCount;
    final flat = editing.$1 * table.columnCount + editing.$2;
    final nextFlat = flat + delta;
    if (nextFlat >= 0 && nextFlat < total) {
      _startEditing(nextFlat ~/ table.columnCount, nextFlat % table.columnCount);
    } else if (delta > 0) {
      // Tabbing past the last cell inserts a new row (Bear behavior).
      _commitCurrentCell();
      final nextTable = widget.viewModel.tableNode.withAddedRow();
      _updateTable(nextTable);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _startEditing(nextTable.rowCount - 1, 0);
        }
      });
    }
  }

  KeyEventResult _handleCellKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final kb = HardwareKeyboard.instance;
    final editing = _editingCell;
    if (editing == null) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.tab) {
      _moveCell(kb.isShiftPressed ? -1 : 1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _commitCurrentCell();
      setState(() => _editingCell = null);
      return KeyEventResult.handled;
    }
    // ^⌘↓ Add Row, ^⌘→ Add Column, ^⌘⌫ Delete Row, ^⇧⌘⌫ Delete Column
    if (kb.isControlPressed && kb.isMetaPressed) {
      final table = widget.viewModel.tableNode;
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        _commitCurrentCell();
        _updateTable(table.withAddedRow(afterRow: editing.$1));
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _commitCurrentCell();
        _updateTable(table.withAddedColumn(afterCol: editing.$2));
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.backspace) {
        _commitCurrentCell();
        setState(() => _editingCell = null);
        if (kb.isShiftPressed) {
          _updateTable(table.withDeletedColumn(editing.$2));
        } else {
          _updateTable(table.withDeletedRow(editing.$1));
        }
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final table = widget.viewModel.tableNode;
    final nodeSelection = widget.viewModel.selection?.nodeSelection;
    final isBlockSelected = nodeSelection is UpstreamDownstreamNodeSelection && !nodeSelection.isCollapsed;

    return BoxComponent(
      key: widget.componentKey,
      opacity: widget.viewModel.opacity,
      child: DecoratedBox(
        key: Key("bear_table_${table.id}"),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(BearThemeData.tableRadius),
          border: Border.all(
            color: isBlockSelected ? theme.accent : theme.cardBorder,
            width: isBlockSelected ? 1.5 : 1.0,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(BearThemeData.tableRadius - 0.5),
          child: Table(
            border: TableBorder.symmetric(
              inside: BorderSide(color: theme.paneDivider, width: 1),
            ),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              for (var r = 0; r < table.rowCount; r++)
                TableRow(
                  decoration: BoxDecoration(
                    color: r == 0
                        ? theme.tableHeaderBackground
                        : r.isEven
                            ? theme.tableAltRowBackground
                            : theme.editorBackground,
                  ),
                  children: [
                    for (var c = 0; c < table.columnCount; c++)
                      _buildCell(
                        table: table,
                        row: r,
                        col: c,
                        theme: theme,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCell({
    required BearTableNode table,
    required int row,
    required int col,
    required BearThemeData theme,
  }) {
    final isHeader = row == 0;
    final isEditing = _editingCell == (row, col);
    final isHovered = _hoveredCell == (row, col);
    final align = table.alignmentForColumn(col);
    final cellText = table.rows[row][col];

    return MouseRegion(
      cursor: SystemMouseCursors.text,
      onEnter: (_) => setState(() => _hoveredCell = (row, col)),
      onExit: (_) {
        if (_hoveredCell == (row, col)) {
          setState(() => _hoveredCell = null);
        }
      },
      child: GestureDetector(
        key: Key("bear_table_cell_${table.id}_${row}_$col"),
        behavior: HitTestBehavior.opaque,
        onTap: () => _startEditing(row, col),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.fromLTRB(14, 10, 22, 10),
              alignment: switch (align) {
                TextAlign.center => Alignment.center,
                TextAlign.right => Alignment.centerRight,
                _ => Alignment.centerLeft,
              },
              child: isEditing
                  ? Focus(
                      onKeyEvent: _handleCellKeyEvent,
                      child: TextField(
                        key: Key("bear_table_input_${row}_$col"),
                        controller: _cellController,
                        focusNode: _cellFocusNode,
                        textAlign: align,
                        maxLines: null,
                        cursorColor: theme.accent,
                        style: TextStyle(
                          fontFamily: BearThemeData.bodyFontFamily,
                          fontFamilyFallback: BearThemeData.bodyFontFallback,
                          fontSize: 14,
                          fontWeight: isHeader ? FontWeight.w700 : FontWeight.w400,
                          color: isHeader ? theme.headingText : theme.bodyText,
                          height: 1.35,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                        ),
                      ),
                    )
                  : _BearRichCellText(
                      text: cellText,
                      isHeader: isHeader,
                      textAlign: align,
                      theme: theme,
                    ),
            ),
            if (isHovered || isEditing)
              Positioned(
                right: 2,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _CellActionsButton(
                    key: Key("bear_table_cell_menu_${row}_$col"),
                    row: row,
                    col: col,
                    table: table,
                    theme: theme,
                    onUpdateTable: (next) {
                      _commitCurrentCell();
                      setState(() => _editingCell = null);
                      _updateTable(next);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Renders rich [AttributedText] inside a Bear table cell (supporting bold, italic,
/// yellow highlight, Bear Red underline, inline code, and Bear Red links with trailing `✎`).
class _BearRichCellText extends StatelessWidget {
  const _BearRichCellText({
    required this.text,
    required this.isHeader,
    required this.textAlign,
    required this.theme,
  });

  final AttributedText text;
  final bool isHeader;
  final TextAlign textAlign;
  final BearThemeData theme;

  @override
  Widget build(BuildContext context) {
    final plain = text.toPlainText();
    final baseStyle = TextStyle(
      fontFamily: BearThemeData.bodyFontFamily,
      fontFamilyFallback: BearThemeData.bodyFontFallback,
      fontSize: 14,
      fontWeight: isHeader ? FontWeight.w700 : FontWeight.w400,
      color: isHeader ? theme.headingText : theme.bodyText,
      height: 1.35,
    );

    if (plain.isEmpty) {
      return Text(" ", style: baseStyle);
    }

    final spans = <InlineSpan>[];
    var runStart = 0;
    var currentAttrs = text.getAllAttributionsAt(0);

    void flush(int start, int end, Set<Attribution> attrs) {
      final slice = plain.substring(start, end);
      var style = baseStyle;
      final isLink = attrs.any((a) => a is LinkAttribution || a is BearWikiLinkAttribution);
      if (attrs.contains(boldAttribution)) {
        style = style.copyWith(fontWeight: FontWeight.w700);
      }
      if (attrs.contains(italicsAttribution)) {
        style = style.copyWith(fontStyle: FontStyle.italic);
      }
      if (attrs.contains(bearUnderlineAttribution)) {
        style = style.copyWith(
          decoration: TextDecoration.underline,
          decorationColor: theme.accent,
          decorationThickness: 1.6,
        );
      }
      if (attrs.contains(bearHighlightAttribution)) {
        style = style.copyWith(backgroundColor: theme.highlightBackground);
      }
      if (attrs.contains(codeAttribution)) {
        style = style.copyWith(
          fontFamily: BearThemeData.codeFontFamily,
          fontFamilyFallback: BearThemeData.codeFontFallback,
          fontSize: 12.5,
          backgroundColor: theme.codeBlockBackground,
        );
      }
      if (isLink) {
        style = style.copyWith(color: theme.accent);
      }

      spans.add(TextSpan(text: slice, style: style));
      if (isLink) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(left: 3),
              child: Icon(
                Icons.edit_outlined,
                size: 11,
                color: theme.accent.withValues(alpha: 0.78),
              ),
            ),
          ),
        );
      }
    }

    for (var i = 1; i < plain.length; i++) {
      final nextAttrs = text.getAllAttributionsAt(i);
      if (!_sameAttrs(currentAttrs, nextAttrs)) {
        flush(runStart, i, currentAttrs);
        runStart = i;
        currentAttrs = nextAttrs;
      }
    }
    flush(runStart, plain.length, currentAttrs);

    return Text.rich(
      TextSpan(children: spans),
      textAlign: textAlign,
    );
  }

  bool _sameAttrs(Set<Attribution> a, Set<Attribution> b) {
    if (a.length != b.length) {
      return false;
    }
    return a.containsAll(b);
  }
}

class _CellActionsButton extends StatelessWidget {
  const _CellActionsButton({
    super.key,
    required this.row,
    required this.col,
    required this.table,
    required this.theme,
    required this.onUpdateTable,
  });

  final int row;
  final int col;
  final BearTableNode table;
  final BearThemeData theme;
  final ValueChanged<BearTableNode> onUpdateTable;

  @override
  Widget build(BuildContext context) {
    final currentAlign = table.alignmentForColumn(col);

    return PopupMenuButton<String>(
      tooltip: "Table Cell Actions",
      padding: EdgeInsets.zero,
      color: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: theme.cardBorder),
      ),
      onSelected: (value) {
        switch (value) {
          case "add_row":
            onUpdateTable(table.withAddedRow(afterRow: row));
          case "add_col":
            onUpdateTable(table.withAddedColumn(afterCol: col));
          case "del_row":
            onUpdateTable(table.withDeletedRow(row));
          case "del_col":
            onUpdateTable(table.withDeletedColumn(col));
          case "align_left":
            onUpdateTable(table.withColumnAlignment(col, TextAlign.left));
          case "align_center":
            onUpdateTable(table.withColumnAlignment(col, TextAlign.center));
          case "align_right":
            onUpdateTable(table.withColumnAlignment(col, TextAlign.right));
          case "copy_md":
            unawaited(Clipboard.setData(ClipboardData(text: table.toMarkdown())));
          case "copy_csv":
            unawaited(Clipboard.setData(ClipboardData(text: table.toCsv())));
        }
      },
      itemBuilder: (context) => [
        _item("add_row", "Add Row", Icons.table_rows_outlined),
        _item("add_col", "Add Column", Icons.view_column_outlined),
        if (row > 0 && table.rowCount > 2) _item("del_row", "Delete Row", Icons.delete_outline, destructive: true),
        if (table.columnCount > 1) _item("del_col", "Delete Column", Icons.delete_outline, destructive: true),
        const PopupMenuDivider(height: 8),
        _alignItem("align_left", "Align Left", Icons.format_align_left, currentAlign == TextAlign.left),
        _alignItem("align_center", "Align Center", Icons.format_align_center, currentAlign == TextAlign.center),
        _alignItem("align_right", "Align Right", Icons.format_align_right, currentAlign == TextAlign.right),
        const PopupMenuDivider(height: 8),
        _item("copy_md", "Copy as Markdown", Icons.copy_outlined),
        _item("copy_csv", "Copy as CSV", Icons.grid_on_outlined),
      ],
      child: Container(
        width: 18,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.codeBlockBackground.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(
          CupertinoIcons.ellipsis_vertical,
          size: 12,
          color: theme.secondaryText,
        ),
      ),
    );
  }

  PopupMenuItem<String> _item(String value, String label, IconData icon, {bool destructive = false}) {
    final color = destructive ? theme.accent : theme.bodyText;
    return PopupMenuItem<String>(
      value: value,
      height: 30,
      child: Row(
        children: [
          Icon(icon, size: 14, color: destructive ? theme.accent : theme.secondaryText),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 12.5, color: color)),
        ],
      ),
    );
  }

  PopupMenuItem<String> _alignItem(String value, String label, IconData icon, bool active) {
    return PopupMenuItem<String>(
      value: value,
      height: 28,
      child: Row(
        children: [
          Icon(icon, size: 14, color: active ? theme.accent : theme.secondaryText),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? theme.accent : theme.bodyText,
            ),
          ),
        ],
      ),
    );
  }
}
