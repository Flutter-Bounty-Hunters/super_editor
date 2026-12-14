import "package:example_docs/infrastructure/editor/docs_editor_commands.dart";
import "package:example_docs/infrastructure/editor/docs_stylesheet.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Google Docs interactive Table component (`S06`, `S09`, `S10`):
/// - Supports Building Block `#F1F3F4` shaded title row + typed header row with column icons (`S09`)
/// - Renders atomic inline Smart Chips (People, File, Date, Dropdown) directly inside table cells
/// - Direct cell editing with `Tab` / `Shift+Tab` traversal and auto-append row past last cell
/// - Hover `+` insert row/column controls and right-click context menu (`Insert row`, `Insert col`, `Delete`, `Table properties`)
/// - Clicking selects the table for the docked `Table properties` sidebar (`S10`)
class DocsTableComponentBuilder implements ComponentBuilder {
  const DocsTableComponentBuilder({
    required this.editor,
    required this.selectedTableNodeId,
    this.isTablePropertiesOpen = false,
    required this.collapsedHiddenNodeIds,
    required this.onSelectTable,
    required this.onOpenTableProperties,
    required this.onSmartChipTap,
  });

  final Editor editor;
  final String? selectedTableNodeId;
  final bool isTablePropertiesOpen;
  final Set<String> collapsedHiddenNodeIds;
  final void Function(String tableNodeId) onSelectTable;
  final void Function(String tableNodeId) onOpenTableProperties;
  final OnSmartChipTap onSmartChipTap;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! DocsTableNode) {
      return null;
    }

    return _DocsTableViewModel(
      nodeId: node.id,
      tableNode: node,
      isSelected: node.id == selectedTableNodeId,
      isTablePropertiesOpen: isTablePropertiesOpen && node.id == selectedTableNodeId,
      isHiddenByCollapse: collapsedHiddenNodeIds.contains(node.id),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _DocsTableViewModel) {
      return null;
    }
    if (componentViewModel.isHiddenByCollapse) {
      return SizedBox.shrink(key: componentContext.componentKey);
    }

    return BoxComponent(
      key: componentContext.componentKey,
      child: _DocsTableWidget(
        viewModel: componentViewModel,
        editor: editor,
        onSelectTable: onSelectTable,
        onOpenTableProperties: onOpenTableProperties,
        onSmartChipTap: onSmartChipTap,
      ),
    );
  }
}

class _DocsTableViewModel extends SingleColumnLayoutComponentViewModel {
  _DocsTableViewModel({
    required super.nodeId,
    required this.tableNode,
    required this.isSelected,
    required this.isTablePropertiesOpen,
    required this.isHiddenByCollapse,
  }) : super(createdAt: DateTime.now(), padding: EdgeInsets.zero);

  final DocsTableNode tableNode;
  final bool isSelected;
  final bool isTablePropertiesOpen;
  final bool isHiddenByCollapse;

  @override
  _DocsTableViewModel copy() => _DocsTableViewModel(
        nodeId: nodeId,
        tableNode: tableNode,
        isSelected: isSelected,
        isTablePropertiesOpen: isTablePropertiesOpen,
        isHiddenByCollapse: isHiddenByCollapse,
      )
        ..maxWidth = maxWidth
        ..padding = padding
        ..opacity = opacity;
}

class _DocsTableWidget extends StatefulWidget {
  const _DocsTableWidget({
    required this.viewModel,
    required this.editor,
    required this.onSelectTable,
    required this.onOpenTableProperties,
    required this.onSmartChipTap,
  });

  final _DocsTableViewModel viewModel;
  final Editor editor;
  final void Function(String tableNodeId) onSelectTable;
  final void Function(String tableNodeId) onOpenTableProperties;
  final OnSmartChipTap onSmartChipTap;

  @override
  State<_DocsTableWidget> createState() => _DocsTableWidgetState();
}

class _DocsTableWidgetState extends State<_DocsTableWidget> {
  var _isHovered = false;
  (int row, int col)? _editingCell;
  final _cellController = TextEditingController();
  var _cellFocusNode = FocusNode();

  @override
  void dispose() {
    _cellController.dispose();
    _cellFocusNode.dispose();
    super.dispose();
  }

  DocsTableNode get _table => widget.viewModel.tableNode;

  void _startEditingCell(int row, int col, {DocsTableNode? sourceTable}) {
    if (_editingCell == (row, col) && sourceTable == null) {
      if (!_cellFocusNode.hasFocus) {
        _cellFocusNode.requestFocus();
      }
      return;
    }
    var table = sourceTable ?? _table;
    if (_editingCell != null && _editingCell != (row, col) && sourceTable == null) {
      table = _commitCellEdit(clearEditing: false);
    }
    widget.onSelectTable(table.id);
    if (row >= table.rowCount || col >= table.columnCount) {
      return;
    }
    final cell = table.rows[row][col];
    final previousFocus = _cellFocusNode;
    final nextFocus = FocusNode();
    setState(() {
      _cellFocusNode = nextFocus;
      _editingCell = (row, col);
      _cellController.text = cell.text.toPlainText(includePlaceholders: false);
      _cellController.selection = TextSelection.collapsed(offset: _cellController.text.length);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previousFocus.dispose();
      if (mounted && identical(_cellFocusNode, nextFocus) && !nextFocus.hasFocus) {
        nextFocus.requestFocus();
      }
    });
  }

  DocsTableNode _commitCellEdit({bool clearEditing = true}) {
    final editing = _editingCell;
    var latestTable = _table;
    if (editing == null) {
      return latestTable;
    }
    final (r, c) = editing;
    if (r < latestTable.rowCount && c < latestTable.columnCount) {
      final oldCell = latestTable.rows[r][c];
      final newPlain = _cellController.text;
      if (newPlain != oldCell.text.toPlainText(includePlaceholders: false)) {
        final nextRows = latestTable.rows.map(List<DocsTableCell>.from).toList();
        nextRows[r][c] = oldCell.copyWith(
          text: AttributedText(newPlain),
        );
        latestTable = latestTable.copyTableWith(rows: nextRows);
        widget.editor.execute([
          ReplaceDocsTableRequest(updatedTable: latestTable),
        ]);
      }
    }
    if (clearEditing) {
      setState(() => _editingCell = null);
    }
    return latestTable;
  }

  void _moveCell({required bool backwards}) {
    final editing = _editingCell;
    if (editing == null) {
      return;
    }
    final latestTable = _commitCellEdit(clearEditing: false);

    final (r, c) = editing;
    final totalCols = latestTable.columnCount;
    final totalRows = latestTable.rowCount;
    if (totalCols == 0 || totalRows == 0) {
      return;
    }

    var nextR = r;
    int nextC = c + (backwards ? -1 : 1);

    if (nextC >= totalCols) {
      nextC = 0;
      nextR += 1;
      if (nextR >= totalRows) {
        // Tab from final cell auto-appends a new row (`ux_behaviors.md` 1.6)
        final updatedTable = _insertRowAt(totalRows, baseTable: latestTable);
        _startEditingCell(totalRows, 0, sourceTable: updatedTable);
        return;
      }
    } else if (nextC < 0) {
      nextC = totalCols - 1;
      nextR -= 1;
      if (nextR < 0) {
        setState(() => _editingCell = null);
        return;
      }
    }

    _startEditingCell(nextR, nextC, sourceTable: latestTable);
  }

  DocsTableNode _insertRowAt(int index, {DocsTableNode? baseTable}) {
    final source = baseTable ?? _table;
    final cols = source.columnCount;
    final nextRows = source.rows.map(List<DocsTableCell>.from).toList();
    nextRows.insert(
      index.clamp(0, nextRows.length),
      List<DocsTableCell>.generate(cols, (_) => DocsTableCell(text: AttributedText())),
    );
    final updated = source.copyTableWith(rows: nextRows);
    widget.editor.execute([
      ReplaceDocsTableRequest(updatedTable: updated),
    ]);
    return updated;
  }

  void _insertColumnAt(int index) {
    final nextRows = _table.rows.map((r) {
      final copy = List<DocsTableCell>.from(r);
      copy.insert(index.clamp(0, copy.length), DocsTableCell(text: AttributedText()));
      return copy;
    }).toList();
    final weights = List<double>.from(_table.effectiveColumnWeights)
      ..insert(index.clamp(0, _table.columnCount), 1.0);
    widget.editor.execute([
      ReplaceDocsTableRequest(
        updatedTable: _table.copyTableWith(rows: nextRows, columnWeights: weights),
      ),
    ]);
  }

  void _deleteRowAt(int index) {
    if (_table.rowCount <= 1) {
      return;
    }
    final nextRows = _table.rows.map(List<DocsTableCell>.from).toList()..removeAt(index);
    setState(() => _editingCell = null);
    widget.editor.execute([
      ReplaceDocsTableRequest(updatedTable: _table.copyTableWith(rows: nextRows)),
    ]);
  }

  void _deleteColumnAt(int index) {
    if (_table.columnCount <= 1) {
      return;
    }
    final nextRows = _table.rows.map((r) => List<DocsTableCell>.from(r)..removeAt(index)).toList();
    final weights = List<double>.from(_table.effectiveColumnWeights)..removeAt(index);
    setState(() => _editingCell = null);
    widget.editor.execute([
      ReplaceDocsTableRequest(
        updatedTable: _table.copyTableWith(rows: nextRows, columnWeights: weights),
      ),
    ]);
  }

  Future<void> _showContextMenu(Offset globalPos, int row, int col) async {
    widget.onSelectTable(_table.id);
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(globalPos.dx, globalPos.dy, globalPos.dx + 1, globalPos.dy + 1),
      color: DocsThemeData.popoverSurface,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      items: [
        _menuItem("row_above", Icons.add, "Insert row above"),
        _menuItem("row_below", Icons.add, "Insert row below"),
        _menuItem("col_left", Icons.add, "Insert column left"),
        _menuItem("col_right", Icons.add, "Insert column right"),
        const PopupMenuDivider(),
        _menuItem("del_row", Icons.delete_outline, "Delete row"),
        _menuItem("del_col", Icons.delete_outline, "Delete column"),
        const PopupMenuDivider(),
        _menuItem("props", Icons.table_chart_outlined, "Table properties"),
      ],
    );
    switch (action) {
      case "row_above":
        _insertRowAt(row);
      case "row_below":
        _insertRowAt(row + 1);
      case "col_left":
        _insertColumnAt(col);
      case "col_right":
        _insertColumnAt(col + 1);
      case "del_row":
        _deleteRowAt(row);
      case "del_col":
        _deleteColumnAt(col);
      case "props":
        widget.onOpenTableProperties(_table.id);
    }
  }

  PopupMenuItem<String> _menuItem(String value, IconData icon, String label) {
    return PopupMenuItem<String>(
      value: value,
      height: 34,
      child: Row(
        children: [
          Icon(icon, size: 16, color: DocsThemeData.chromeInk),
          const SizedBox(width: 10),
          Text(label, style: DocsThemeData.uiTextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final table = _table;
    final weights = table.effectiveColumnWeights;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 22, bottom: 6),
            child: Column(
              key: Key("docs_table_${table.id}"),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Optional Building Block Title Row (`S09`)
                if (table.title != null && table.title!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: DocsThemeData.tableBuildingBlockHeaderBg,
                      border: Border(
                        top: BorderSide(color: table.borderColor, width: table.borderWidth),
                        left: BorderSide(color: table.borderColor, width: table.borderWidth),
                        right: BorderSide(color: table.borderColor, width: table.borderWidth),
                      ),
                    ),
                    child: Text(
                      table.title!,
                      style: DocsThemeData.uiTextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: DocsThemeData.bodyTextPrimary,
                      ),
                    ),
                  ),

                Table(
                  columnWidths: {
                    for (int c = 0; c < table.columnCount; c++) c: FlexColumnWidth(weights[c]),
                  },
                  border: TableBorder.all(
                    color: table.borderColor,
                    width: table.borderWidth,
                  ),
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    for (int r = 0; r < table.rowCount; r++)
                      TableRow(
                        decoration: BoxDecoration(
                          color: (r == 0 && table.hasStyledHeaderRow)
                              ? (table.headerBackgroundColor ?? DocsThemeData.tableBuildingBlockHeaderBg)
                              : null,
                        ),
                        children: [
                          for (int c = 0; c < table.columnCount; c++) _buildCell(r, c),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Hover quick-actions strip (Insert row, Insert column, Table properties)
          if (_isHovered || (widget.viewModel.isSelected && !widget.viewModel.isTablePropertiesOpen))
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: DocsThemeData.popoverSurface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFDADCE0)),
                  boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 4, offset: Offset(0, 1))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _miniTableBtn(
                      buttonKey: const Key("docs_table_mini_add_row"),
                      icon: Icons.add,
                      label: "Add row",
                      onTap: () {
                        final latest = _commitCellEdit();
                        _insertRowAt(latest.rowCount, baseTable: latest);
                      },
                    ),
                    const SizedBox(width: 4),
                    _miniTableBtn(
                      buttonKey: const Key("docs_table_mini_add_col"),
                      icon: Icons.view_column_outlined,
                      label: "Add col",
                      onTap: () {
                        _commitCellEdit();
                        _insertColumnAt(table.columnCount);
                      },
                    ),
                    const SizedBox(width: 4),
                    _miniTableBtn(
                      buttonKey: const Key("docs_table_mini_properties"),
                      icon: Icons.tune,
                      label: "Properties",
                      onTap: () {
                        _commitCellEdit();
                        widget.onOpenTableProperties(table.id);
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _miniTableBtn({
    Key? buttonKey,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: buttonKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12.5, color: DocsThemeData.chromeInk),
            const SizedBox(width: 3),
            Text(label, style: DocsThemeData.uiTextStyle(fontSize: 11, color: DocsThemeData.chromeInk)),
          ],
        ),
      ),
    );
  }

  Widget _buildCell(int r, int c) {
    final table = _table;
    final cell = table.rows[r][c];
    final isHeader = r == 0 && table.hasStyledHeaderRow;
    final isEditing = _editingCell == (r, c);

    final hasTitleBanner = table.title != null && table.title!.isNotEmpty;
    final defaultHeaderBg = hasTitleBanner
        ? const Color(0xFFF8F9FA)
        : (table.headerBackgroundColor ?? DocsThemeData.tableBuildingBlockHeaderBg);
    final bgColor = cell.backgroundColor ?? (isHeader ? defaultHeaderBg : Colors.transparent);
    final textColor = isHeader ? (table.headerTextColor ?? DocsThemeData.bodyTextPrimary) : DocsThemeData.bodyTextPrimary;

    final baseStyle = TextStyle(
      fontFamily: DocsThemeData.defaultDocumentFontFamily,
      fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
      fontSize: 13.5,
      fontWeight: isHeader ? (hasTitleBanner ? FontWeight.w400 : FontWeight.w600) : FontWeight.w400,
      color: textColor,
      height: 1.3,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isEditing ? null : () => _startEditingCell(r, c),
      onSecondaryTapUp: (details) => _showContextMenu(details.globalPosition, r, c),
      child: Container(
        key: Key("docs_table_${table.id}_r${r}_c$c"),
        color: bgColor,
        padding: EdgeInsets.all(table.cellPadding),
        constraints: const BoxConstraints(minHeight: 34),
        child: isEditing
            ? Focus(
                onKeyEvent: (node, event) {
                  if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.tab) {
                    _moveCell(backwards: HardwareKeyboard.instance.isShiftPressed);
                    return KeyEventResult.handled;
                  }
                  if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
                    _commitCellEdit();
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: TextField(
                  key: ValueKey("docs_table_cell_editor_${table.id}_${r}_$c"),
                  controller: _cellController,
                  focusNode: _cellFocusNode,
                  autofocus: true,
                  style: baseStyle,
                  cursorColor: isHeader && table.headerTextColor == Colors.white ? Colors.white : Colors.black,
                  cursorWidth: 1.5,
                  maxLines: null,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                  ),
                  onTapOutside: (_) => _commitCellEdit(),
                  onSubmitted: (_) => _commitCellEdit(),
                ),
              )
            : _buildCellRichContent(cell, baseStyle, isHeader),
      ),
    );
  }

  Widget _buildCellRichContent(DocsTableCell cell, TextStyle baseStyle, bool isHeader) {
    final spans = <InlineSpan>[];

    if (cell.headerIcon != null) {
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.only(right: 5),
            child: Icon(
              cell.headerIcon,
              size: 14,
              color: baseStyle.color?.withValues(alpha: 0.72) ?? DocsThemeData.chromeMutedInk,
            ),
          ),
        ),
      );
    }

    final text = cell.text;
    if (text.isEmpty && cell.headerIcon == null) {
      return const SizedBox(height: 16);
    }

    // Walk text and placeholders sequentially so Smart Chips render interactively inside cells (`S09`, `S12`)
    final plain = text.toPlainText(includePlaceholders: true);
    var runStart = 0;

    void flushTextRun(int endExclusive) {
      if (endExclusive <= runStart) {
        return;
      }
      final sub = text.copyText(runStart, endExclusive);
      final chunk = sub.toPlainText(includePlaceholders: false);
      if (chunk.isEmpty) {
        return;
      }

      // Apply basic inline styles (bold, italic, link, inline code) inside table cells
      final attrs = text.getAllAttributionsAt(runStart);
      var s = baseStyle;
      if (attrs.contains(boldAttribution)) {
        s = s.copyWith(fontWeight: FontWeight.w700);
      }
      if (attrs.contains(italicsAttribution)) {
        s = s.copyWith(fontStyle: FontStyle.italic);
      }
      if (attrs.any((a) => a is LinkAttribution)) {
        s = s.copyWith(
          color: DocsThemeData.linkBlue,
          decoration: TextDecoration.underline,
          decorationColor: DocsThemeData.linkBlue,
        );
      }
      if (attrs.any((a) => a.id == "docs_inline_code")) {
        s = s.copyWith(
          fontFamily: DocsThemeData.monoFontFamily,
          fontFamilyFallback: DocsThemeData.monoFontFallback,
          color: DocsThemeData.inlineCodeGreen,
          fontSize: 12.5,
        );
      }
      spans.add(TextSpan(text: chunk, style: s));
    }

    for (var i = 0; i < plain.length; i++) {
      final placeholder = text.placeholders[i];
      if (placeholder != null) {
        flushTextRun(i);
        final chipWidget = buildDocsSmartChipWidget(
          context: context,
          textStyle: baseStyle,
          placeholder: placeholder,
          onTap: widget.onSmartChipTap,
        );
        if (chipWidget != null) {
          spans.add(WidgetSpan(alignment: PlaceholderAlignment.middle, child: chipWidget));
        }
        runStart = i + 1;
      }
    }
    flushTextRun(plain.length);

    return RichText(
      textAlign: cell.textAlign,
      text: TextSpan(style: baseStyle, children: spans),
    );
  }
}
