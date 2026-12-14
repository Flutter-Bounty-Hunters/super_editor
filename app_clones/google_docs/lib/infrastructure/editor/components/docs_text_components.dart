import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Returns heading rank `1..6` if [node] is a `Heading 1`..`Heading 6` paragraph, else `null`.
int? docsHeadingRank(DocumentNode node) {
  if (node is! ParagraphNode) {
    return null;
  }
  final blockType = node.getMetadataValue("blockType");
  if (blockType == header1Attribution) {
    return 1;
  }
  if (blockType == header2Attribution) {
    return 2;
  }
  if (blockType == header3Attribution) {
    return 3;
  }
  if (blockType == header4Attribution) {
    return 4;
  }
  if (blockType == header5Attribution) {
    return 5;
  }
  if (blockType == header6Attribution) {
    return 6;
  }
  return null;
}

/// Computes the set of node IDs hidden beneath any collapsed headings in Pageless mode (`S15`, `C03`).
Set<String> computeCollapsedHiddenNodeIds(Document document, {required bool isPageless}) {
  if (!isPageless) {
    return const <String>{};
  }
  final hidden = <String>{};
  int? activeCollapsedRank;

  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i)!;
    final rank = docsHeadingRank(node);

    if (activeCollapsedRank != null) {
      if (rank != null && rank <= activeCollapsedRank) {
        activeCollapsedRank = null;
      } else {
        hidden.add(node.id);
        continue;
      }
    }

    if (rank != null && node.metadata[DocsNodeMetadata.collapsedHeading] == true) {
      activeCollapsedRank = rank;
    }
  }
  return hidden;
}

/// Enhanced Google Docs Paragraph & Heading component builder supporting:
/// - Pageless collapsible heading gutter chevrons (`v` / `>` — `S15`, `C03`)
/// - Paged left-margin blue line numbers (`#1E49BA` — `S16`)
/// - Non-printing pilcrow markers (`¶` — `S16`)
/// - First-line indent from horizontal ruler (`S02`, `S10`)
class DocsParagraphComponentBuilder implements ComponentBuilder {
  const DocsParagraphComponentBuilder({
    required this.isPageless,
    required this.showLineNumbers,
    required this.showNonPrintingChars,
    required this.collapsedHiddenNodeIds,
    required this.onToggleHeadingCollapse,
    this.onTapLink,
    this.onTapEmptyLineAtTrigger,
    this.activeCaretNodeId,
  });

  final bool isPageless;
  final bool showLineNumbers;
  final bool showNonPrintingChars;
  final Set<String> collapsedHiddenNodeIds;
  final void Function(String nodeId) onToggleHeadingCollapse;
  final void Function(String url, String nodeId, Offset globalPos)? onTapLink;
  final void Function(String nodeId)? onTapEmptyLineAtTrigger;
  final String? activeCaretNodeId;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ParagraphNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    TextAlign textAlign = (textDirection == TextDirection.ltr) ? TextAlign.left : TextAlign.right;
    final alignName = node.getMetadataValue("textAlign");
    switch (alignName) {
      case "left":
        textAlign = TextAlign.left;
      case "center":
        textAlign = TextAlign.center;
      case "right":
        textAlign = TextAlign.right;
      case "justify":
        textAlign = TextAlign.justify;
    }

    // Compute 1-based visual line number index for Paged mode (`S16`).
    var lineNumber = 0;
    if (showLineNumbers && !isPageless) {
      for (var i = 0; i < document.nodeCount; i++) {
        final n = document.getNodeAt(i);
        if (n is TextNode && n.text.isNotEmpty) {
          lineNumber++;
        }
        if (n?.id == node.id) {
          break;
        }
      }
    }

    final rank = docsHeadingRank(node);
    final isCollapsed = node.metadata[DocsNodeMetadata.collapsedHeading] == true;
    final firstLineIndent = (node.metadata[DocsNodeMetadata.firstLineIndentPx] as num?)?.toDouble() ?? 0.0;

    return _DocsParagraphViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      text: node.text,
      textStyleBuilder: noStyleBuilder,
      textDirection: textDirection,
      textAlignment: textAlign,
      selectionColor: DocsThemeData.selectionFill,
      isHiddenByCollapse: collapsedHiddenNodeIds.contains(node.id),
      headingRank: rank,
      isHeadingCollapsed: isCollapsed,
      isPageless: isPageless,
      lineNumber: (showLineNumbers && !isPageless && node.text.isNotEmpty) ? lineNumber : null,
      showNonPrintingChars: showNonPrintingChars,
      firstLineIndentPx: firstLineIndent,
      showInlineAtHint: document.nodeCount > 1 && node.text.isEmpty && node.id == activeCaretNodeId && rank == null,
      isBlockquote: node.getMetadataValue("blockType") == blockquoteAttribution,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _DocsParagraphViewModel) {
      return null;
    }

    if (componentViewModel.isHiddenByCollapse) {
      return SizedBox.shrink(key: componentContext.componentKey);
    }

    return _DocsParagraphComponent(
      textKey: componentContext.componentKey,
      viewModel: componentViewModel,
      onToggleHeadingCollapse: onToggleHeadingCollapse,
      onTapEmptyLineAtTrigger: onTapEmptyLineAtTrigger,
    );
  }
}

class _DocsParagraphViewModel extends ParagraphComponentViewModel {
  _DocsParagraphViewModel({
    required super.nodeId,
    super.createdAt,
    required super.text,
    required super.textStyleBuilder,
    super.textDirection,
    super.textAlignment,
    required super.selectionColor,
    required this.isHiddenByCollapse,
    required this.headingRank,
    required this.isHeadingCollapsed,
    required this.isPageless,
    required this.lineNumber,
    required this.showNonPrintingChars,
    required this.firstLineIndentPx,
    required this.showInlineAtHint,
    required this.isBlockquote,
  });

  final bool isHiddenByCollapse;
  final int? headingRank;
  final bool isHeadingCollapsed;
  final bool isPageless;
  final int? lineNumber;
  final bool showNonPrintingChars;
  final double firstLineIndentPx;
  final bool showInlineAtHint;
  final bool isBlockquote;

  @override
  _DocsParagraphViewModel copy() {
    return _DocsParagraphViewModel(
      nodeId: nodeId,
      createdAt: createdAt,
      text: text.copy(),
      textStyleBuilder: textStyleBuilder,
      textDirection: textDirection,
      textAlignment: textAlignment,
      selectionColor: selectionColor,
      isHiddenByCollapse: isHiddenByCollapse,
      headingRank: headingRank,
      isHeadingCollapsed: isHeadingCollapsed,
      isPageless: isPageless,
      lineNumber: lineNumber,
      showNonPrintingChars: showNonPrintingChars,
      firstLineIndentPx: firstLineIndentPx,
      showInlineAtHint: showInlineAtHint,
      isBlockquote: isBlockquote,
    )
      ..maxWidth = maxWidth
      ..padding = padding
      ..opacity = opacity
      ..inlineWidgetBuilders = inlineWidgetBuilders
      ..selection = selection
      ..highlightWhenEmpty = highlightWhenEmpty
      ..composingRegion = composingRegion
      ..showComposingRegionUnderline = showComposingRegionUnderline
      ..spellingErrorUnderlineStyle = spellingErrorUnderlineStyle
      ..spellingErrors = spellingErrors;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _DocsParagraphViewModel &&
          isHiddenByCollapse == other.isHiddenByCollapse &&
          headingRank == other.headingRank &&
          isHeadingCollapsed == other.isHeadingCollapsed &&
          isPageless == other.isPageless &&
          lineNumber == other.lineNumber &&
          showNonPrintingChars == other.showNonPrintingChars &&
          firstLineIndentPx == other.firstLineIndentPx &&
          showInlineAtHint == other.showInlineAtHint &&
          isBlockquote == other.isBlockquote;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(
        super.hashCode,
        isHiddenByCollapse,
        headingRank,
        isHeadingCollapsed,
        isPageless,
        lineNumber,
        showNonPrintingChars,
        firstLineIndentPx,
        showInlineAtHint,
        isBlockquote,
      );
}

class _DocsParagraphComponent extends StatefulWidget {
  const _DocsParagraphComponent({
    required this.textKey,
    required this.viewModel,
    required this.onToggleHeadingCollapse,
    this.onTapEmptyLineAtTrigger,
  });

  final GlobalKey textKey;
  final _DocsParagraphViewModel viewModel;
  final void Function(String nodeId) onToggleHeadingCollapse;
  final void Function(String nodeId)? onTapEmptyLineAtTrigger;

  @override
  State<_DocsParagraphComponent> createState() => _DocsParagraphComponentState();
}

class _DocsParagraphComponentState extends State<_DocsParagraphComponent> {
  var _textHovered = false;
  var _chevronHovered = false;

  bool get _isHovered => _textHovered || _chevronHovered;

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final canCollapse = vm.isPageless && vm.headingRank != null;

    Widget textWidget = _DocsFirstLineIndentTextComponent(
      key: widget.textKey,
      firstLineIndentPx: vm.firstLineIndentPx,
      text: vm.text,
      textAlign: vm.textAlignment,
      textDirection: vm.textDirection,
      textStyleBuilder: vm.textStyleBuilder,
      inlineWidgetBuilders: vm.inlineWidgetBuilders,
      metadata: vm.blockType != null ? {"blockType": vm.blockType} : const {},
      textSelection: vm.selection,
      selectionColor: vm.selectionColor,
      highlightWhenEmpty: vm.highlightWhenEmpty,
    );

    if (vm.isBlockquote) {
      textWidget = Container(
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: Color(0xFFDADCE0), width: 3),
          ),
        ),
        padding: const EdgeInsets.only(left: 14),
        child: textWidget,
      );
    }

    if (canCollapse) {
      textWidget = MouseRegion(
        opaque: false,
        onEnter: (_) => setState(() => _textHovered = true),
        onExit: (_) => setState(() => _textHovered = false),
        child: textWidget,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Left-margin blue line number in Paged mode (`S16`)
        if (vm.lineNumber != null)
          Positioned(
            left: -46,
            top: 1,
            width: 34,
            child: Text(
              "${vm.lineNumber}",
              textAlign: TextAlign.right,
              style: DocsThemeData.uiTextStyle(
                fontSize: 11.5,
                color: DocsThemeData.nonPrintingCharBlue,
              ),
            ),
          ),

        // Main text content + hit-testable Pageless collapse chevron (`S15`, `C03`) + optional pilcrow (`¶`)
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (canCollapse)
              MouseRegion(
                onEnter: (_) => setState(() => _chevronHovered = true),
                onExit: (_) => setState(() => _chevronHovered = false),
                child: SizedBox(
                  width: 26,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Tooltip(
                      message: vm.isHeadingCollapsed ? "Expand heading" : "Collapse heading",
                      waitDuration: const Duration(milliseconds: 600),
                      child: InkWell(
                        key: Key("docs_heading_collapse_${vm.nodeId}"),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => widget.onToggleHeadingCollapse(vm.nodeId),
                        child: Opacity(
                          opacity: (vm.isHeadingCollapsed || _isHovered) ? 1.0 : 0.0,
                          child: Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _isHovered ? const Color(0xFFECEEF1) : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              vm.isHeadingCollapsed ? Icons.chevron_right : Icons.expand_more,
                              size: 16,
                              color: DocsThemeData.chromeInk,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(child: textWidget),
              if (vm.showNonPrintingChars)
                const Padding(
                  padding: EdgeInsets.only(left: 2),
                  child: Text(
                    "¶",
                    style: TextStyle(
                      color: DocsThemeData.nonPrintingCharBlue,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),

          if (vm.showInlineAtHint && widget.onTapEmptyLineAtTrigger != null)
            Positioned(
              left: 6,
              top: 1,
              child: Tooltip(
                message: "Type @ to insert",
                child: InkWell(
                  key: Key("docs_inline_at_hint_${vm.nodeId}"),
                  borderRadius: BorderRadius.circular(6),
                  hoverColor: const Color(0xFFF1F3F4),
                  onTap: () => widget.onTapEmptyLineAtTrigger!(vm.nodeId),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
                    child: Text(
                      "Type @ to insert",
                      style: TextStyle(
                        fontFamily: DocsThemeData.defaultDocumentFontFamily,
                        fontFamilyFallback: DocsThemeData.defaultDocumentFontFallback,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF9AA0A6),
                      ),
                    ),
                  ),
                ),
              ),
          ),
      ],
    );
  }
}

@immutable
class _FirstLineIndentPlaceholder {
  const _FirstLineIndentPlaceholder(this.width);

  final double width;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is _FirstLineIndentPlaceholder && other.width == width;

  @override
  int get hashCode => width.hashCode;
}

/// Renders a [TextComponent] with true first-line-only indentation (`firstLineIndentPx > 0`).
///
/// Prepends an invisible inline spacer placeholder at visual offset `0` so line 1 starts at
/// `firstLineIndentPx` while wrapped lines 2+ return flush to the paragraph's left indent,
/// transparently translating all [DocumentComponent] and [TextComposable] positions by `±1`.
class _DocsFirstLineIndentTextComponent extends StatefulWidget {
  const _DocsFirstLineIndentTextComponent({
    super.key,
    required this.firstLineIndentPx,
    required this.text,
    required this.textStyleBuilder,
    this.textAlign,
    this.textDirection,
    this.inlineWidgetBuilders = const [],
    this.metadata = const {},
    this.textSelection,
    this.selectionColor = Colors.lightBlueAccent,
    this.highlightWhenEmpty = false,
  });

  final double firstLineIndentPx;
  final AttributedText text;
  final AttributionStyleBuilder textStyleBuilder;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final InlineWidgetBuilderChain inlineWidgetBuilders;
  final Map<String, dynamic> metadata;
  final TextSelection? textSelection;
  final Color selectionColor;
  final bool highlightWhenEmpty;

  @override
  State<_DocsFirstLineIndentTextComponent> createState() => _DocsFirstLineIndentTextComponentState();
}

class _DocsFirstLineIndentTextComponentState extends State<_DocsFirstLineIndentTextComponent>
    with DocumentComponent<_DocsFirstLineIndentTextComponent>
    implements TextComposable {
  final _innerKey = GlobalKey<TextComponentState>();

  int get _shift => widget.firstLineIndentPx > 0 ? 1 : 0;

  TextComponentState get _inner => _innerKey.currentState!;

  TextNodePosition _toInnerPos(NodePosition pos) {
    final textPos = pos as TextNodePosition;
    if (_shift == 0) {
      return textPos;
    }
    return TextNodePosition(offset: textPos.offset + _shift, affinity: textPos.affinity);
  }

  TextNodePosition _fromInnerPos(TextNodePosition pos) {
    if (_shift == 0) {
      return pos;
    }
    final clamped = (pos.offset - _shift).clamp(0, widget.text.length);
    return TextNodePosition(offset: clamped, affinity: pos.affinity);
  }

  TextNodeSelection _fromInnerSelection(TextNodeSelection selection) {
    if (_shift == 0) {
      return selection;
    }
    return TextNodeSelection(
      baseOffset: (selection.baseOffset - _shift).clamp(0, widget.text.length),
      extentOffset: (selection.extentOffset - _shift).clamp(0, widget.text.length),
      affinity: selection.affinity,
      isDirectional: selection.isDirectional,
    );
  }

  @override
  NodePosition? getPositionAtOffset(Offset localOffset) {
    final innerPos = _inner.getPositionAtOffset(localOffset);
    if (innerPos is! TextNodePosition) {
      return innerPos;
    }
    return _fromInnerPos(innerPos);
  }

  @override
  Offset getOffsetForPosition(NodePosition nodePosition) {
    return _inner.getOffsetForPosition(_toInnerPos(nodePosition));
  }

  @override
  CaretGeometry getCaretForPosition(NodePosition nodePosition) {
    return _inner.getCaretForPosition(_toInnerPos(nodePosition));
  }

  @override
  Rect getEdgeForPosition(NodePosition nodePosition) {
    return _inner.getEdgeForPosition(_toInnerPos(nodePosition));
  }

  @override
  Rect getRectForPosition(NodePosition nodePosition) {
    return _inner.getRectForPosition(_toInnerPos(nodePosition));
  }

  @override
  Rect getRectForSelection(NodePosition baseNodePosition, NodePosition extentNodePosition) {
    return _inner.getRectForSelection(_toInnerPos(baseNodePosition), _toInnerPos(extentNodePosition));
  }

  @override
  NodePosition getBeginningPosition() => const TextNodePosition(offset: 0);

  @override
  NodePosition getBeginningPositionNearX(double x) {
    return _fromInnerPos(_inner.getBeginningPositionNearX(x));
  }

  @override
  NodePosition? movePositionLeft(NodePosition currentPosition, [MovementModifier? movementModifier]) {
    final innerNext = _inner.movePositionLeft(_toInnerPos(currentPosition), movementModifier);
    if (innerNext == null) {
      return null;
    }
    if (innerNext.offset < _shift) {
      return null;
    }
    return _fromInnerPos(innerNext);
  }

  @override
  NodePosition? movePositionRight(NodePosition currentPosition, [MovementModifier? movementModifier]) {
    final innerNext = _inner.movePositionRight(_toInnerPos(currentPosition), movementModifier);
    if (innerNext == null) {
      return null;
    }
    return _fromInnerPos(innerNext);
  }

  @override
  NodePosition? movePositionUp(NodePosition currentPosition) {
    final innerNext = _inner.movePositionUp(_toInnerPos(currentPosition));
    if (innerNext == null) {
      return null;
    }
    return _fromInnerPos(innerNext);
  }

  @override
  NodePosition? movePositionDown(NodePosition currentPosition) {
    final innerNext = _inner.movePositionDown(_toInnerPos(currentPosition));
    if (innerNext == null) {
      return null;
    }
    return _fromInnerPos(innerNext);
  }

  @override
  NodePosition getEndPosition() => TextNodePosition(offset: widget.text.length);

  @override
  NodePosition getEndPositionNearX(double x) {
    return _fromInnerPos(_inner.getEndPositionNearX(x));
  }

  @override
  NodeSelection? getSelectionInRange(Offset localBaseOffset, Offset localExtentOffset) {
    final innerSel = _inner.getSelectionInRange(localBaseOffset, localExtentOffset);
    return _fromInnerSelection(innerSel);
  }

  @override
  NodeSelection getCollapsedSelectionAt(NodePosition nodePosition) {
    final textPos = nodePosition as TextNodePosition;
    return TextNodeSelection.collapsed(offset: textPos.offset, affinity: textPos.affinity);
  }

  @override
  NodeSelection getSelectionBetween({
    required NodePosition basePosition,
    required NodePosition extentPosition,
  }) {
    final base = basePosition as TextNodePosition;
    final extent = extentPosition as TextNodePosition;
    return TextNodeSelection(
      baseOffset: base.offset,
      extentOffset: extent.offset,
      affinity: extent.affinity,
    );
  }

  @override
  NodeSelection getSelectionOfEverything() {
    return TextNodeSelection(baseOffset: 0, extentOffset: widget.text.length);
  }

  @override
  MouseCursor? getDesiredCursorAtOffset(Offset localOffset) {
    return _inner.getDesiredCursorAtOffset(localOffset);
  }

  @override
  String getAllText() => widget.text.toPlainText();

  @override
  String getContiguousTextAt(TextNodePosition textPosition) {
    final sel = getContiguousTextSelectionAt(textPosition);
    final plain = widget.text.toPlainText();
    return plain.substring(sel.start.clamp(0, plain.length), sel.end.clamp(0, plain.length));
  }

  @override
  TextNodeSelection getWordSelectionAt(TextNodePosition textNodePosition) {
    return _fromInnerSelection(_inner.getWordSelectionAt(_toInnerPos(textNodePosition)));
  }

  @override
  TextNodeSelection getContiguousTextSelectionAt(TextNodePosition textPosition) {
    return _fromInnerSelection(_inner.getContiguousTextSelectionAt(_toInnerPos(textPosition)));
  }

  @override
  TextNodePosition? getPositionOneLineUp(TextNodePosition textNodePosition) {
    final innerNext = _inner.getPositionOneLineUp(_toInnerPos(textNodePosition));
    return innerNext == null ? null : _fromInnerPos(innerNext);
  }

  @override
  TextNodePosition? getPositionOneLineDown(TextNodePosition textNodePosition) {
    final innerNext = _inner.getPositionOneLineDown(_toInnerPos(textNodePosition));
    return innerNext == null ? null : _fromInnerPos(innerNext);
  }

  @override
  TextNodePosition getPositionAtStartOfLine(TextNodePosition textNodePosition) {
    return _fromInnerPos(_inner.getPositionAtStartOfLine(_toInnerPos(textNodePosition)));
  }

  @override
  TextNodePosition getPositionAtEndOfLine(TextNodePosition textNodePosition) {
    return _fromInnerPos(_inner.getPositionAtEndOfLine(_toInnerPos(textNodePosition)));
  }

  @override
  Widget build(BuildContext context) {
    final hasIndent = _shift > 0;
    final displayText = hasIndent
        ? widget.text.insertPlaceholder(0, _FirstLineIndentPlaceholder(widget.firstLineIndentPx))
        : widget.text;
    final displaySelection = (hasIndent && widget.textSelection != null)
        ? TextSelection(
            baseOffset: widget.textSelection!.baseOffset + _shift,
            extentOffset: widget.textSelection!.extentOffset + _shift,
            affinity: widget.textSelection!.affinity,
            isDirectional: widget.textSelection!.isDirectional,
          )
        : widget.textSelection;

    return TextComponent(
      key: _innerKey,
      text: displayText,
      textAlign: widget.textAlign,
      textDirection: widget.textDirection,
      textStyleBuilder: widget.textStyleBuilder,
      inlineWidgetBuilders: [
        (context, textStyle, placeholder) {
          if (placeholder is _FirstLineIndentPlaceholder) {
            return SizedBox(width: placeholder.width, height: 1);
          }
          return null;
        },
        ...widget.inlineWidgetBuilders,
      ],
      metadata: widget.metadata,
      textSelection: displaySelection,
      selectionColor: widget.selectionColor,
      highlightWhenEmpty: widget.highlightWhenEmpty,
    );
  }
}

/// Interactive Google Docs Checklist component (`S15`, `C03`):
/// - `14×14px` rounded square checkbox (`#5F6368` border unchecked, `#1A73E8` filled checked)
/// - Checked items render with strikethrough and muted ink (or without strikethrough if configured)
/// - Supports nested indentation via `Tab` / `Shift+Tab`
class DocsTaskComponentBuilder implements ComponentBuilder {
  const DocsTaskComponentBuilder({
    required this.editor,
    required this.collapsedHiddenNodeIds,
  });

  final Editor editor;
  final Set<String> collapsedHiddenNodeIds;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! TaskNode) {
      return null;
    }

    return _DocsTaskViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      isComplete: node.isComplete,
      setComplete: (bool? isComplete) {
        if (isComplete == null) {
          return;
        }
        editor.execute([
          ChangeTaskCompletionRequest(nodeId: node.id, isComplete: isComplete),
        ]);
      },
      text: node.text,
      textStyleBuilder: noStyleBuilder,
      selectionColor: DocsThemeData.selectionFill,
      strikethroughOnComplete: node.metadata[DocsNodeMetadata.checklistStrikethrough] != false,
      isHiddenByCollapse: collapsedHiddenNodeIds.contains(node.id),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _DocsTaskViewModel) {
      return null;
    }

    if (componentViewModel.isHiddenByCollapse) {
      return SizedBox.shrink(key: componentContext.componentKey);
    }

    return _DocsTaskComponent(
      textKey: componentContext.componentKey,
      viewModel: componentViewModel,
    );
  }
}

class _DocsTaskViewModel extends TaskComponentViewModel {
  _DocsTaskViewModel({
    required super.nodeId,
    super.createdAt,
    super.padding = EdgeInsets.zero,
    required super.isComplete,
    required super.setComplete,
    required super.text,
    required super.textStyleBuilder,
    required super.selectionColor,
    required this.strikethroughOnComplete,
    required this.isHiddenByCollapse,
  });

  final bool strikethroughOnComplete;
  final bool isHiddenByCollapse;

  @override
  _DocsTaskViewModel copy() {
    return _DocsTaskViewModel(
      nodeId: nodeId,
      createdAt: createdAt,
      isComplete: isComplete,
      setComplete: setComplete,
      text: text.copy(),
      textStyleBuilder: textStyleBuilder,
      selectionColor: selectionColor,
      strikethroughOnComplete: strikethroughOnComplete,
      isHiddenByCollapse: isHiddenByCollapse,
    )
      ..maxWidth = maxWidth
      ..padding = padding
      ..opacity = opacity
      ..inlineWidgetBuilders = inlineWidgetBuilders
      ..selection = selection
      ..highlightWhenEmpty = highlightWhenEmpty;
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _DocsTaskViewModel &&
          strikethroughOnComplete == other.strikethroughOnComplete &&
          isHiddenByCollapse == other.isHiddenByCollapse;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, strikethroughOnComplete, isHiddenByCollapse);
}

class _DocsTaskComponent extends StatelessWidget {
  const _DocsTaskComponent({
    required this.textKey,
    required this.viewModel,
  });

  final GlobalKey textKey;
  final _DocsTaskViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final checked = viewModel.isComplete;
    final strike = checked && viewModel.strikethroughOnComplete;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          // Matches Google Docs S15 checklist hanging indent (~0.2in checkbox, ~0.5in text start)
          padding: const EdgeInsets.only(left: 14, top: 2.5, right: 10),
          child: GestureDetector(
            key: Key("docs_checkbox_${viewModel.nodeId}"),
            onTap: () => viewModel.setComplete?.call(!checked),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 110),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: checked ? DocsThemeData.primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(
                    color: checked ? DocsThemeData.primaryBlue : DocsThemeData.chromeMutedInk,
                    width: 1.35,
                  ),
                ),
                child: checked
                    ? const Icon(Icons.check, size: 10.5, color: Colors.white)
                    : null,
              ),
            ),
          ),
        ),
        Expanded(
          child: TextComponent(
            key: textKey,
            text: viewModel.text,
            textStyleBuilder: (attributions) {
              final base = viewModel.textStyleBuilder(attributions);
              if (!strike) {
                return base;
              }
              return base.copyWith(
                color: DocsThemeData.mutedDateInk,
                decoration: TextDecoration.lineThrough,
                decorationColor: DocsThemeData.mutedDateInk,
              );
            },
            inlineWidgetBuilders: viewModel.inlineWidgetBuilders,
            textSelection: viewModel.selection,
            selectionColor: viewModel.selectionColor,
            highlightWhenEmpty: viewModel.highlightWhenEmpty,
          ),
        ),
      ],
    );
  }
}

/// Google Docs multi-level list item component builder matching official Docs cycling:
/// - Unordered bullets cycle by `indent % 3`: solid circle (`●`) -> hollow circle (`○`) -> solid square (`■`).
/// - Ordered numerals cycle by `indent % 3`: Arabic (`1.`) -> lower-alpha (`a.`) -> lower-roman (`i.`).
/// - Standard Google Docs `36px` (`0.5 in`) indent step per nesting level.
/// - Collapses cleanly to `SizedBox.shrink` when under a collapsed Pageless heading.
class DocsListItemComponentBuilder implements ComponentBuilder {
  static double _docsListIndentCalculator(TextStyle textStyle, int indent) {
    return (indent + 1) * 36.0;
  }

  static OrderedListNumeralStyle _docsNumeralStyleForIndent(int indent) {
    return switch (indent % 3) {
      1 => OrderedListNumeralStyle.lowerAlpha,
      2 => OrderedListNumeralStyle.lowerRoman,
      _ => OrderedListNumeralStyle.arabic,
    };
  }

  static Widget _docsUnorderedDotBuilder(BuildContext context, UnorderedListItemComponent component) {
    final attributions = component.text
        .getAllAttributionsAt(0)
        .where((a) => a is! DocsSuggestedInsertionAttribution && a is! DocsSuggestedDeletionAttribution)
        .toSet();
    final textStyle = component.styleBuilder(attributions);
    final color = component.dotStyle?.color ?? textStyle.color ?? DocsThemeData.bodyTextPrimary;

    final level = component.indent % 3;
    final Widget marker = switch (level) {
      // Level 1: hollow circle (`○`)
      1 => Container(
          width: 5.5,
          height: 5.5,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.25),
          ),
        ),
      // Level 2: solid square (`■`)
      2 => Container(
          width: 4.8,
          height: 4.8,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(0.5),
          ),
        ),
      // Level 0: solid filled disc (`●`)
      _ => Container(
          width: 5.2,
          height: 5.2,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
    };

    return Align(
      alignment: Alignment.centerRight,
      child: Text.rich(
        TextSpan(
          text: "\u200C",
          style: textStyle,
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: marker,
            ),
          ],
        ),
        textScaler: TextScaler.noScaling,
      ),
    );
  }

  const DocsListItemComponentBuilder({
    required this.collapsedHiddenNodeIds,
  });

  final Set<String> collapsedHiddenNodeIds;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ListItemNode) {
      return null;
    }

    final textDirection = getParagraphDirection(node.text.toPlainText());
    final textAlignment = textDirection == TextDirection.ltr ? TextAlign.left : TextAlign.right;

    if (node.type == ListItemType.unordered) {
      return UnorderedListItemComponentViewModel(
        nodeId: node.id,
        createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
        indent: node.indent,
        text: node.text,
        textDirection: textDirection,
        textAlignment: textAlignment,
        textStyleBuilder: noStyleBuilder,
        selectionColor: DocsThemeData.selectionFill,
      );
    }

    final ordinalValue = computeListItemOrdinalValue(node, document);
    return OrderedListItemComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      indent: node.indent,
      ordinalValue: ordinalValue,
      numeralStyle: _docsNumeralStyleForIndent(node.indent),
      text: node.text,
      textDirection: textDirection,
      textAlignment: textAlignment,
      textStyleBuilder: noStyleBuilder,
      selectionColor: DocsThemeData.selectionFill,
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! UnorderedListItemComponentViewModel &&
        componentViewModel is! OrderedListItemComponentViewModel) {
      return null;
    }

    if (collapsedHiddenNodeIds.contains(componentViewModel.nodeId)) {
      return SizedBox.shrink(key: componentContext.componentKey);
    }

    if (componentViewModel is UnorderedListItemComponentViewModel) {
      return UnorderedListItemComponent(
        componentKey: componentContext.componentKey,
        text: componentViewModel.text,
        styleBuilder: componentViewModel.textStyleBuilder,
        indent: componentViewModel.indent,
        dotBuilder: _docsUnorderedDotBuilder,
        dotStyle: componentViewModel.dotStyle,
        indentCalculator: _docsListIndentCalculator,
        textSelection: componentViewModel.selection,
        textDirection: componentViewModel.textDirection,
        textAlignment: componentViewModel.textAlignment,
        maxLines: componentViewModel.maxLines,
        overflow: componentViewModel.overflow,
        selectionColor: componentViewModel.selectionColor,
        highlightWhenEmpty: componentViewModel.highlightWhenEmpty,
        underlines: componentViewModel.createUnderlines(),
        inlineWidgetBuilders: componentViewModel.inlineWidgetBuilders,
      );
    }

    final orderedVm = componentViewModel as OrderedListItemComponentViewModel;
    return OrderedListItemComponent(
      componentKey: componentContext.componentKey,
      indent: orderedVm.indent,
      listIndex: orderedVm.ordinalValue!,
      numeralStyle: _docsNumeralStyleForIndent(orderedVm.indent),
      indentCalculator: _docsListIndentCalculator,
      text: orderedVm.text,
      textDirection: orderedVm.textDirection,
      textAlignment: orderedVm.textAlignment,
      maxLines: orderedVm.maxLines,
      overflow: orderedVm.overflow,
      styleBuilder: orderedVm.textStyleBuilder,
      textSelection: orderedVm.selection,
      selectionColor: orderedVm.selectionColor,
      highlightWhenEmpty: orderedVm.highlightWhenEmpty,
      underlines: orderedVm.createUnderlines(),
      inlineWidgetBuilders: orderedVm.inlineWidgetBuilders,
    );
  }
}
