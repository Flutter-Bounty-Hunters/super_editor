// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Custom Quill v2 component builder handling Paragraph, Headings H1-H6,
/// Blockquote (`4px solid #CCCCCC`, `16px` left pad), Ordered Lists
/// (`1.` -> `a.` -> `i.` 3-level cycle), Bullet Lists (`•`), and Interactive
/// Checklists (`☐`/`☑` in `#777777`, click to toggle, NO strikethrough),
/// all with full indent (`0..8`), alignment, and RTL support (`S03`, `S09`, `S10`).
class QuillTextComponentBuilder implements ComponentBuilder {
  const QuillTextComponentBuilder({
    required this.onToggleChecklistItem,
    this.placeholderText = "Compose an epic...",
  });

  final void Function(String nodeId) onToggleChecklistItem;
  final String placeholderText;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is QuillCodeBlockLineNode) {
      return null;
    }

    if (node is ParagraphNode) {
      final isBlankDoc = document.nodeCount == 1 && node.text.isEmpty;
      final blockType = node.getMetadataValue("blockType");
      final isQuote = blockType == blockquoteAttribution;
      final indent = (node.getMetadataValue(QuillMetadataKeys.indent) as int?) ?? 0;
      return QuillTextBlockViewModel(
        nodeId: node.id,
        text: node.text,
        textStyleBuilder: noStyleBuilder,
        selectionColor: const Color(0xFFACCEF7),
        kind: isQuote ? QuillBlockKind.blockquote : QuillBlockKind.paragraph,
        indent: indent,
        textAlignment: _parseAlign(node.getMetadataValue(QuillMetadataKeys.textAlign)),
        textDirection: _parseDirection(node.getMetadataValue(QuillMetadataKeys.direction)),
        showPlaceholder: isBlankDoc,
        placeholderText: placeholderText,
      );
    }

    if (node is ListItemNode) {
      final marker = node.type == ListItemType.ordered
          ? _computeOrderedMarker(document, node)
          : "\u2022";
      return QuillTextBlockViewModel(
        nodeId: node.id,
        text: node.text,
        textStyleBuilder: noStyleBuilder,
        selectionColor: const Color(0xFFACCEF7),
        kind: node.type == ListItemType.ordered ? QuillBlockKind.orderedList : QuillBlockKind.bulletList,
        indent: node.indent,
        listMarker: marker,
        textAlignment: _parseAlign(node.getMetadataValue(QuillMetadataKeys.textAlign)),
        textDirection: _parseDirection(node.getMetadataValue(QuillMetadataKeys.direction)),
      );
    }

    if (node is TaskNode) {
      return QuillTextBlockViewModel(
        nodeId: node.id,
        text: node.text,
        textStyleBuilder: noStyleBuilder,
        selectionColor: const Color(0xFFACCEF7),
        kind: QuillBlockKind.checklist,
        indent: node.indent,
        isChecked: node.isComplete,
        textAlignment: _parseAlign(node.getMetadataValue(QuillMetadataKeys.textAlign)),
        textDirection: _parseDirection(node.getMetadataValue(QuillMetadataKeys.direction)),
      );
    }

    return null;
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! QuillTextBlockViewModel) {
      return null;
    }
    return QuillTextBlockComponent(
      textKey: componentContext.componentKey,
      viewModel: componentViewModel,
      onToggleChecklist: componentViewModel.kind == QuillBlockKind.checklist
          ? () => onToggleChecklistItem(componentViewModel.nodeId)
          : null,
    );
  }
}

/// Computes Quill's exact 3-level ordered list counter (`1.` -> `a.` -> `i.` -> `1.`).
String _computeOrderedMarker(Document document, ListItemNode target) {
  final targetIdx = document.getNodeIndexById(target.id);
  var count = 1;
  for (var i = targetIdx - 1; i >= 0; i--) {
    final n = document.getNodeAt(i);
    if (n is! ListItemNode || n.type != ListItemType.ordered) {
      break;
    }
    if (n.indent < target.indent) {
      break;
    }
    if (n.indent == target.indent) {
      count++;
    }
  }
  final cycle = target.indent % 3;
  if (cycle == 1) {
    return "${_toAlpha(count)}.";
  }
  if (cycle == 2) {
    return "${_toLowerRoman(count)}.";
  }
  return "$count.";
}

String _toAlpha(int n) {
  var num = n;
  final buf = StringBuffer();
  while (num > 0) {
    num--;
    buf.write(String.fromCharCode(97 + (num % 26)));
    num ~/= 26;
  }
  return buf.toString().split("").reversed.join();
}

String _toLowerRoman(int n) {
  const table = [
    (1000, "m"),
    (900, "cm"),
    (500, "d"),
    (400, "cd"),
    (100, "c"),
    (90, "xc"),
    (50, "l"),
    (40, "xl"),
    (10, "x"),
    (9, "ix"),
    (5, "v"),
    (4, "iv"),
    (1, "i"),
  ];
  var rem = n.clamp(1, 3999);
  final buf = StringBuffer();
  for (final (val, sym) in table) {
    while (rem >= val) {
      buf.write(sym);
      rem -= val;
    }
  }
  return buf.toString();
}

TextAlign _parseAlign(Object? raw) {
  return switch (raw) {
    "center" => TextAlign.center,
    "right" => TextAlign.right,
    "justify" => TextAlign.justify,
    _ => TextAlign.left,
  };
}

TextDirection _parseDirection(Object? raw) {
  return raw == "rtl" ? TextDirection.rtl : TextDirection.ltr;
}

enum QuillBlockKind {
  paragraph,
  blockquote,
  orderedList,
  bulletList,
  checklist,
}

class QuillTextBlockViewModel extends SingleColumnLayoutComponentViewModel with TextComponentViewModel {
  QuillTextBlockViewModel({
    required super.nodeId,
    required this.text,
    required this.textStyleBuilder,
    required this.selectionColor,
    required this.kind,
    this.indent = 0,
    this.listMarker = "",
    this.isChecked = false,
    this.textAlignment = TextAlign.left,
    this.textDirection = TextDirection.ltr,
    this.showPlaceholder = false,
    this.placeholderText = "",
    this.selection,
    this.highlightWhenEmpty = false,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
  }) : super(createdAt: null);

  @override
  AttributedText text;

  @override
  AttributionStyleBuilder textStyleBuilder;

  @override
  InlineWidgetBuilderChain inlineWidgetBuilders = const [];

  @override
  TextDirection textDirection;

  @override
  TextAlign textAlignment;

  @override
  int? maxLines;

  @override
  TextOverflow overflow;

  @override
  TextSelection? selection;

  @override
  Color selectionColor;

  @override
  bool highlightWhenEmpty;

  final QuillBlockKind kind;
  final int indent;
  final String listMarker;
  final bool isChecked;
  final bool showPlaceholder;
  final String placeholderText;

  @override
  SingleColumnLayoutComponentViewModel copy() {
    return internalCopy(
      QuillTextBlockViewModel(
        nodeId: nodeId,
        text: text.copyText(0),
        textStyleBuilder: textStyleBuilder,
        selectionColor: selectionColor,
        kind: kind,
        indent: indent,
        listMarker: listMarker,
        isChecked: isChecked,
        textAlignment: textAlignment,
        textDirection: textDirection,
        showPlaceholder: showPlaceholder,
        placeholderText: placeholderText,
        selection: selection,
        highlightWhenEmpty: highlightWhenEmpty,
        maxLines: maxLines,
        overflow: overflow,
        padding: padding,
        opacity: opacity,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is QuillTextBlockViewModel &&
          runtimeType == other.runtimeType &&
          text == other.text &&
          kind == other.kind &&
          indent == other.indent &&
          listMarker == other.listMarker &&
          isChecked == other.isChecked &&
          textAlignment == other.textAlignment &&
          textDirection == other.textDirection &&
          showPlaceholder == other.showPlaceholder &&
          selection == other.selection &&
          selectionColor == other.selectionColor &&
          composingRegion == other.composingRegion;

  @override
  int get hashCode =>
      super.hashCode ^
      text.hashCode ^
      kind.hashCode ^
      indent.hashCode ^
      listMarker.hashCode ^
      isChecked.hashCode ^
      textAlignment.hashCode ^
      textDirection.hashCode ^
      showPlaceholder.hashCode ^
      selection.hashCode;
}

class QuillTextBlockComponent extends StatelessWidget {
  const QuillTextBlockComponent({
    super.key,
    required this.textKey,
    required this.viewModel,
    this.onToggleChecklist,
  });

  final GlobalKey textKey;
  final QuillTextBlockViewModel viewModel;
  final VoidCallback? onToggleChecklist;

  @override
  Widget build(BuildContext context) {
    final isRtl = viewModel.textDirection == TextDirection.rtl;
    final isList = viewModel.kind == QuillBlockKind.orderedList ||
        viewModel.kind == QuillBlockKind.bulletList ||
        viewModel.kind == QuillBlockKind.checklist;

    final baseIndent = isList
        ? QuillMetrics.listBaseIndentPx + (viewModel.indent * QuillMetrics.indentStepPx)
        : viewModel.indent * QuillMetrics.indentStepPx;

    Widget textWidget = SizedBox(
      width: double.infinity,
      child: Stack(
        alignment: isRtl ? Alignment.topRight : Alignment.topLeft,
        children: [
          if (viewModel.showPlaceholder && viewModel.text.isEmpty)
            IgnorePointer(
              child: Text(
                viewModel.placeholderText,
                style: const TextStyle(
                  fontFamily: QuillTypography.sansSerifFamily,
                  fontSize: QuillTypography.bodyFontSize,
                  height: QuillTypography.bodyLineHeight,
                  fontStyle: FontStyle.italic,
                  color: QuillColors.placeholder,
                ),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: TextComponent(
              key: textKey,
              text: viewModel.text,
              textStyleBuilder: viewModel.textStyleBuilder,
              inlineWidgetBuilders: viewModel.inlineWidgetBuilders,
              textAlign: viewModel.textAlignment,
              textDirection: viewModel.textDirection,
              textSelection: viewModel.selection,
              selectionColor: viewModel.selectionColor,
              highlightWhenEmpty: viewModel.highlightWhenEmpty,
            ),
          ),
        ],
      ),
    );

    if (isList) {
      final markerWidget = _buildMarker(isRtl);
      textWidget = Directionality(
        textDirection: viewModel.textDirection,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            markerWidget,
            Expanded(child: textWidget),
          ],
        ),
      );
    }

    if (viewModel.kind == QuillBlockKind.blockquote) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: EdgeInsets.only(
          left: isRtl ? 0 : QuillMetrics.blockquotePaddingLeft + baseIndent,
          right: isRtl ? QuillMetrics.blockquotePaddingLeft + baseIndent : 0,
        ),
        decoration: BoxDecoration(
          border: Border(
            left: isRtl
                ? BorderSide.none
                : const BorderSide(color: QuillColors.border, width: QuillMetrics.blockquoteBarWidth),
            right: isRtl
                ? const BorderSide(color: QuillColors.border, width: QuillMetrics.blockquoteBarWidth)
                : BorderSide.none,
          ),
        ),
        child: textWidget,
      );
    }

    if (baseIndent > 0) {
      return Padding(
        padding: EdgeInsets.only(
          left: isRtl ? 0 : baseIndent,
          right: isRtl ? baseIndent : 0,
        ),
        child: textWidget,
      );
    }

    return textWidget;
  }

  Widget _buildMarker(bool isRtl) {
    if (viewModel.kind == QuillBlockKind.checklist) {
      return MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onToggleChecklist,
          child: Container(
            width: 20,
            padding: EdgeInsets.only(
              top: 4,
              right: isRtl ? 0 : 4,
              left: isRtl ? 4 : 0,
            ),
            alignment: isRtl ? Alignment.centerLeft : Alignment.centerRight,
            child: CustomPaint(
              size: const Size(11, 11),
              painter: _QuillChecklistBoxPainter(
                isChecked: viewModel.isChecked,
                color: QuillColors.checklistMarker,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 24,
      padding: EdgeInsets.only(
        right: isRtl ? 0 : 5,
        left: isRtl ? 5 : 0,
      ),
      alignment: isRtl ? Alignment.topLeft : Alignment.topRight,
      child: Text(
        viewModel.listMarker,
        style: const TextStyle(
          fontFamily: QuillTypography.sansSerifFamily,
          fontSize: QuillTypography.bodyFontSize,
          height: QuillTypography.bodyLineHeight,
          color: QuillColors.textPrimary,
        ),
      ),
    );
  }
}

class _QuillChecklistBoxPainter extends CustomPainter {
  const _QuillChecklistBoxPainter({
    required this.isChecked,
    required this.color,
  });

  final bool isChecked;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final boxPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(rect, boxPaint);

    if (isChecked) {
      final checkPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final checkPath = Path()
        ..moveTo(size.width * 0.22, size.height * 0.52)
        ..lineTo(size.width * 0.43, size.height * 0.74)
        ..lineTo(size.width * 0.79, size.height * 0.28);
      canvas.drawPath(checkPath, checkPaint);
    }
  }

  @override
  bool shouldRepaint(_QuillChecklistBoxPainter oldDelegate) =>
      oldDelegate.isChecked != isChecked || oldDelegate.color != color;
}
